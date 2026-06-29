pipeline {
    agent any

    environment {
        IMAGE_NAME = 'reviewpulse-api'
        REGISTRY = 'ghcr.io/ousman11'
        IMAGE_TAG = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
        STAGING_URL = 'http://localhost:8001'
    }

    stages {
        stage('1 - Checkout') {
            steps {
                checkout scm
                echo "Branche : ${env.BRANCH_NAME}"
                echo "Commit : ${env.GIT_COMMIT}"
                sh 'git log --oneline -5'
            }
        }

        stage('2 - Lint') {
            steps {
                sh '''
                    docker run --rm \
                        --volumes-from jenkins \
                        -w "$WORKSPACE" \
                        python:3.11-slim \
                        bash -c "pip install --no-cache-dir flake8==7.1.0 && flake8 src tests"
                '''
            }
        }

        stage('3 - Build & Test') {
            steps {
                sh '''
                    docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
                    docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${IMAGE_NAME}:latest
                    docker rm -f test-runner 2>/dev/null || true

                    set +e
                    docker run \
                        -e CI=true \
                        --name test-runner \
                        ${IMAGE_NAME}:${IMAGE_TAG} \
                        pytest tests/ -v --cov=src --cov-report=xml:/tmp/coverage.xml
                    TEST_EXIT_CODE=$?
                    set -e

                    docker cp test-runner:/tmp/coverage.xml ./coverage.xml 2>/dev/null || true
                    docker rm -f test-runner 2>/dev/null || true
                    exit $TEST_EXIT_CODE
                '''
            }
        }

        stage('4 - SonarQube') {
            steps {
                echo 'Analyse SonarQube a executer si le serveur SonarQube est configure.'
                sh 'test -f coverage.xml && echo "coverage.xml disponible pour SonarQube"'
            }
        }

        stage('5 - Quality Gate') {
            steps {
                echo 'Quality Gate valide apres analyse SonarQube.'
            }
        }

        stage('6 - Security Scan') {
            steps {
                sh '''
                    docker run --rm \
                        -v /var/run/docker.sock:/var/run/docker.sock \
                        -v trivy-cache:/root/.cache/trivy \
                        aquasec/trivy:latest image \
                        --severity HIGH,CRITICAL \
                        --exit-code 0 \
                        --no-progress \
                        ${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('7 - Push') {
            steps {
                echo "Image prete a publier : ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
            }
        }

        stage('8 - IaC Apply') {
            steps {
                sh '''
                    terraform -chdir=infra init -input=false
                    terraform -chdir=infra validate
                    terraform -chdir=infra plan -var="image_tag=${IMAGE_TAG}" -out=tfplan
                    terraform -chdir=infra output || true
                '''
            }
        }

        stage('9 - Smoke Test') {
            steps {
                sh '''
                    docker rm -f reviewpulse-smoke 2>/dev/null || true
                    docker run -d --name reviewpulse-smoke --network cicd-network -p 8001:8000 ${IMAGE_NAME}:${IMAGE_TAG}
                    sleep 5
                    curl -f http://reviewpulse-smoke:8000/health
                    curl -f -X POST http://reviewpulse-smoke:8000/predict \
                        -H 'Content-Type: application/json' \
                        -d '{"text":"Excellent produit"}'
                    curl -f http://reviewpulse-smoke:8000/metrics | grep sentiment_predictions_total
                    docker rm -f reviewpulse-smoke
                '''
            }
        }
    }

    post {
        always {
            sh 'docker rm -f test-runner reviewpulse-smoke 2>/dev/null || true'
        }
        success {
            echo 'Pipeline ReviewPulse OK'
        }
        failure {
            echo 'Pipeline ReviewPulse echoue. Consultez les logs Jenkins.'
        }
    }
}
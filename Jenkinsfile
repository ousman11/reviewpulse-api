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
                        -v "$(pwd)":/app \
                        -w /app \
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
            environment {
                SONARQUBE_TOKEN = credentials('sonar-token')
            }
            steps {
                withSonarQubeEnv('sonarqube') {
                    sh '''
                        docker run --rm \
                            --network cicd-network \
                            --volumes-from jenkins \
                            -w "$WORKSPACE" \
                            -e SONAR_HOST_URL="$SONAR_HOST_URL" \
                            -e SONAR_TOKEN="$SONARQUBE_TOKEN" \
                            sonarsource/sonar-scanner-cli:latest \
                            sonar-scanner \
                                -Dsonar.projectKey=reviewpulse-api \
                                -Dsonar.sources=src \
                                -Dsonar.tests=tests \
                                -Dsonar.python.version=3.11 \
                                -Dsonar.python.coverage.reportPaths=coverage.xml
                    '''
                }
            }
        }

        stage('5 - Quality Gate') {
            steps {
                timeout(time: 15, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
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
            when {
                branch 'main'
            }
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'github-token',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login ghcr.io -u "$DOCKER_USER" --password-stdin
                        docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                        docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${REGISTRY}/${IMAGE_NAME}:latest
                        docker push ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                        docker push ${REGISTRY}/${IMAGE_NAME}:latest
                    '''
                }
            }
        }

        stage('8 - IaC Apply') {
            when {
                branch 'main'
            }
            steps {
                sh '''
                    terraform -chdir=infra init -input=false
                    terraform -chdir=infra validate
                    terraform -chdir=infra plan -var="image_tag=${IMAGE_TAG}" -out=tfplan
                    terraform -chdir=infra apply -auto-approve tfplan
                    terraform -chdir=infra output
                    docker compose -f monitoring/docker-compose.yml up -d
                '''
            }
        }

        stage('9 - Smoke Test') {
            when {
                branch 'main'
            }
            steps {
                sh '''
                    curl -f ${STAGING_URL}/health
                    curl -f -X POST ${STAGING_URL}/predict \
                        -H 'Content-Type: application/json' \
                        -d '{"text":"Excellent produit"}'
                    curl -f ${STAGING_URL}/metrics | grep sentiment_predictions_total
                    curl -f http://localhost:9090/-/ready
                    curl -f http://localhost:9090/api/v1/targets
                    curl -f http://localhost:3000/api/health
                '''
            }
        }
    }

    post {
        always {
            sh 'docker rm -f test-runner 2>/dev/null || true'
        }
        success {
            echo 'Pipeline ReviewPulse OK'
        }
        failure {
            echo 'Pipeline ReviewPulse echoue. Consultez les logs Jenkins.'
        }
    }
}

# ReviewPulse API

ReviewPulse est une API REST FastAPI utilisee pour le projet groupe DevOps. L'application analyse un court texte client et retourne un sentiment `POSITIF`, `NEGATIF` ou `NEUTRE` avec un score de confiance.

Le projet sert de support pour une chaine CI/CD complete :

`Code -> Docker -> Jenkins -> SonarQube -> Trivy -> Registry -> Terraform -> Monitoring`

## Fonctionnalites

- API REST avec FastAPI
- Endpoint `GET /health` pour verifier que l'application repond `200 OK`
- Endpoint `POST /predict` pour analyser un texte
- Endpoint `GET /metrics` expose au format Prometheus
- Tests unitaires avec generation de `coverage.xml`
- Dockerfile optimise avec image Python slim
- Pipeline Jenkins en 9 stages
- Analyse SonarQube et scan Trivy
- Deploiement staging avec Terraform
- Monitoring Prometheus + Grafana

## Lancer localement

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn src.main:app --reload
```

Verification :

```bash
curl http://localhost:8000/health
```

## Tests et coverage

```bash
pytest tests/ -v --cov=src --cov-report=xml
```

## Docker

```bash
docker build -t reviewpulse-api:latest .
docker compose up -d
curl http://localhost:8080/health
```

Le `docker-compose.yml` declare un healthcheck et utilise le reseau `cicd-network`.

## Pipeline Jenkins

Le fichier `Jenkinsfile` contient les 9 stages demandes :

1. Checkout
2. Lint
3. Build & Test
4. SonarQube
5. Quality Gate
6. Security Scan
7. Push
8. IaC Apply
9. Smoke Test

Credentials Jenkins attendus :

- `sonar-token` : token SonarQube
- `github-token` : token GitHub/GHCR pour pousser l'image Docker

Configuration Jenkins attendue :

- SonarQube server nomme `sonarqube`
- Docker disponible sur l'agent Jenkins
- Terraform disponible sur l'agent Jenkins
- Reseau Docker `cicd-network` cree par Terraform ou Docker Compose

## Terraform

```bash
cd infra
terraform init
terraform validate
terraform plan
terraform apply -auto-approve
terraform output
```

L'application staging est exposee par defaut sur :

```text
http://localhost:8001
```

## Monitoring

```bash
docker network create cicd-network 2>/dev/null || true
cd monitoring
docker compose up -d
```

Services :

- Prometheus : http://localhost:9090
- Grafana : http://localhost:3000
- Application staging : http://localhost:8001
- Metriques : http://localhost:8001/metrics

Dans Prometheus, verifier la page :

```text
http://localhost:9090/targets
```

La cible `reviewpulse-api` doit etre en statut `UP`.

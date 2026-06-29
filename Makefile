.PHONY: install lint test coverage run docker-build docker-run docker-stop compose-up compose-down

install:
	pip install -r requirements.txt

lint:
	flake8 src tests

test:
	pytest tests/ -v

coverage:
	pytest tests/ -v --cov=src --cov-report=term-missing --cov-report=xml

run:
	uvicorn src.main:app --reload

docker-build:
	docker build -t reviewpulse-api:latest .

docker-run:
	docker run -d --name reviewpulse-api -p 8080:8000 reviewpulse-api:latest

docker-stop:
	docker stop reviewpulse-api && docker rm reviewpulse-api

compose-up:
	docker compose up -d

compose-down:
	docker compose down

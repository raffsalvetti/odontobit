SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

ENV_FILE := $(if $(wildcard .env.local),.env.local,.env.example)
API_DIR := services/api
MIGRATIONS_DIR := $(API_DIR)/migrations

.PHONY: help up build down reset db-migrate db-migrate-down api-run web-run dev-seed sqlc lint test openapi-gen openapi-check docs-check skills-check verify

help: ## Lista os alvos disponíveis do Makefile
	@grep -E '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

up: ## Sobe PostgreSQL 16, Firebase Auth Emulator e Mailpit localmente
	docker compose --env-file $(ENV_FILE) up -d postgres firebase-auth-emulator mailpit

build: ## Reconstrói as imagens Docker locais (ex.: após alterar docker/firebase/)
	docker compose --env-file $(ENV_FILE) build firebase-auth-emulator

down: ## Derruba os containers locais preservando volumes
	docker compose --env-file $(ENV_FILE) down

reset: ## Derruba os containers locais e apaga volumes de dev (apenas APP_ENV=local)
	@SHELL_APP_ENV="$${APP_ENV:-}"; \
	set -a && source $(ENV_FILE) && set +a; \
	if [ -n "$${SHELL_APP_ENV}" ] && [ "$${SHELL_APP_ENV}" != "local" ]; then \
		echo "ERRO: 'make reset' só pode ser executado em modo de desenvolvimento (APP_ENV=local; shell atual: $${SHELL_APP_ENV})." >&2; \
		exit 1; \
	fi; \
	if [ "$${APP_ENV:-}" != "local" ]; then \
		echo "ERRO: 'make reset' só pode ser executado em modo de desenvolvimento (APP_ENV=local; $(ENV_FILE) atual: $${APP_ENV:-<vazio>})." >&2; \
		exit 1; \
	fi; \
	docker compose --env-file $(ENV_FILE) down -v

db-migrate: ## Aplica migrations goose usando a role odontobit_migrator
	@set -a && source $(ENV_FILE) && set +a && \
	goose -dir $(MIGRATIONS_DIR) postgres "$${DATABASE_URL_MIGRATOR}" up

db-migrate-down: ## Reverte a última migration goose usando odontobit_migrator
	@set -a && source $(ENV_FILE) && set +a && \
	goose -dir $(MIGRATIONS_DIR) postgres "$${DATABASE_URL_MIGRATOR}" down

api-run: ## Sobe services/api em modo APP_ENV=local
	@set -a && source $(ENV_FILE) && set +a && \
	cd $(API_DIR) && go run ./cmd/api

web-run: ## Sobe apps/manager em Flutter Web com porta fixa 3000 alinhada ao CORS e links de convite
	cd apps/manager && flutter run -d chrome --web-port=3000 \
		--dart-define=API_BASE_URL=http://localhost:8080 \
		--dart-define=USE_FIREBASE_EMULATOR=true \
		--dart-define=FIREBASE_PROJECT_ID=demo-odontobit

dev-seed: ## Provisiona tenant e usuário master locais de forma idempotente via admin-cli
	@set -a && source $(ENV_FILE) && set +a && \
	cd $(API_DIR) && go run ./cmd/admin-cli tenants provision \
		--country BR \
		--locale pt-BR \
		--currency BRL \
		--timezone America/Sao_Paulo \
		--plan ESSENCIAL \
		--legal-name "Clínica OdontoBit Dev Ltda" \
		--trade-name "OdontoBit Dev" \
		--full-name "Admin OdontoBit Dev" \
		--email admin@clinica.local \
		--is-dentist \
		--send-invite \
		--reason "dev-seed local" \
		--idempotency-key dev-seed-local-01

sqlc: ## Gera e valida código SQL tipado com sqlc
	cd $(API_DIR) && sqlc generate && sqlc vet

lint: ## Executa golangci-lint v2 em services/api
	cd $(API_DIR) && golangci-lint run

test: ## Executa suíte completa Go com detector de race conditions
	cd $(API_DIR) && go test -race -v ./...

openapi-gen: ## Regenera docs/api/openapi.yaml a partir dos contratos Huma v2
	cd $(API_DIR) && go run ./cmd/openapi-gen

openapi-check: ## Verifica se docs/api/openapi.yaml está sincronizado com o código Go
	cd $(API_DIR) && go run ./cmd/openapi-gen --check

docs-check: ## Executa os validadores estritos da documentação e cobertura RTM em docs/
	python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict
	python3 .agents/skills/fatiamento-sprint-odontobit/scripts/validar_cobertura_sprint.py --all --strict

skills-check: ## Valida todas as skills em .agents/skills/ e executa seus testes unitários
	python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py --all --strict
	python3 -B -m unittest discover -s .agents/skills/especificacao-odontobit/tests -p "test_*.py" -v
	python3 -B -m unittest discover -s .agents/skills/criador-skills-odontobit/tests -p "test_*.py" -v
	python3 -B -m unittest discover -s .agents/skills/fatiamento-sprint-odontobit/tests -p "test_*.py" -v
	python3 -B -m unittest discover -s .agents/skills/execucao-fatia-odontobit/tests -p "test_*.py" -v
	python3 -B -m unittest discover -s .agents/skills/engenharia-flutter-odontobit/tests -p "test_*.py" -v

verify: docs-check skills-check sqlc lint test openapi-check ## Executa bateria completa de verificação local (docs, skills e backend Go)

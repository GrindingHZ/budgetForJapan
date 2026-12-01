SHELL := /bin/bash
.DEFAULT_GOAL := help

FVM ?= fvm
ADB ?= $(shell command -v adb 2>/dev/null || echo $(HOME)/Library/Android/sdk/platform-tools/adb)

.PHONY: help up down down-v logs test test-api test-e2e test-mobile openapi mobile-run mobile-apk adb-reverse grant-listener infra-synth

help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z0-9_-]+:.*##/ { printf "  %-16s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

up: ## Start Postgres, LocalStack and the API
	docker compose up -d --build --wait

down: ## Stop the stack (keeps data)
	docker compose down

down-v: ## Stop the stack and delete its data
	docker compose down -v

logs: ## Follow API logs
	docker compose logs -f --tail=200 api

test: test-api test-mobile ## API unit and app tests

test-api: ## API unit tests
	npm --prefix services/api test

test-e2e: ## API end-to-end tests (needs Docker)
	npm --prefix services/api run test:e2e

test-mobile: ## App tests
	cd apps/mobile && $(FVM) flutter test

openapi: ## Regenerate packages/api-contract/openapi.json
	npm --prefix services/api run openapi

mobile-run: ## Run the dev app against the local API
	cd apps/mobile && $(FVM) flutter run --flavor dev --dart-define-from-file=env/local.json

mobile-apk: ## Build the dev debug APK
	cd apps/mobile && $(FVM) flutter build apk --debug --flavor dev --dart-define-from-file=env/local.json

adb-reverse: ## Forward ports 3000 and 4566 to a phone on USB
	$(ADB) reverse tcp:3000 tcp:3000
	$(ADB) reverse tcp:4566 tcp:4566

grant-listener: ## Grant notification access to the dev app
	$(ADB) shell cmd notification allow_listener my.bolui.app.dev/my.bolui.app.listener.ExpenseNotificationListener

infra-synth: ## Build, test and synth the CDK app (no AWS credentials needed)
	cd infra/cdk && npm ci && npm run build && npm test && npx cdk synth -c env=dev

# BoLui developer commands. Run `make` or `make help` for the list.
# Spec 15.1 (local stack), 15.2 (emulator), 15.3 (Fake Bank), 15.4 (seed).

SHELL := /bin/bash
.DEFAULT_GOAL := help

COMPOSE       ?= docker compose
FVM           ?= fvm
# adb from PATH, else the Android SDK default location (ANDROID_HOME or macOS default).
ANDROID_SDK   ?= $(or $(ANDROID_HOME),$(HOME)/Library/Android/sdk)
ADB           ?= $(shell command -v adb 2>/dev/null || echo $(ANDROID_SDK)/platform-tools/adb)
SCENARIO      ?= morning
APP_ID_DEV    := my.bolui.app.dev
LISTENER      := my.bolui.app.listener.ExpenseNotificationListener
FAKE_BANK_FLAVORS := maybank tng grab gwallet generic
POSTGRES_HOST_PORT ?= 5433
# Host-side URL (seed, local scripts). Containers use postgres:5432.
HOST_DATABASE_URL ?= postgres://bolui:bolui@localhost:$(POSTGRES_HOST_PORT)/bolui

.PHONY: help up up-tools down down-v logs ps seed test test-api test-sim test-mobile test-e2e \
        sim openapi mobile-run mobile-apk fake-bank adb-reverse grant-listener infra-synth

help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "BoLui make targets:\n"} /^[a-zA-Z0-9_-]+:.*##/ { printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# ---------- Local stack ----------
up: ## Start postgres, localstack, api and sim-worker (waits for health)
	$(COMPOSE) up -d --build --wait postgres localstack api sim-worker

up-tools: ## Start the stack plus adminer on :8080
	$(COMPOSE) --profile tools up -d --build --wait

down: ## Stop and remove containers (keeps volumes)
	$(COMPOSE) --profile tools down

down-v: ## Stop and delete containers AND volumes (wipes the local DB)
	$(COMPOSE) --profile tools down -v

logs: ## Follow logs (SERVICE=api to filter)
	$(COMPOSE) logs -f --tail=200 $(SERVICE)

ps: ## Show container status
	$(COMPOSE) --profile tools ps

seed: ## Load the 10 personas (spec 15.4) into the running stack
	npm --prefix seed ci
	DATABASE_URL=$(HOST_DATABASE_URL) S3_ENDPOINT=http://localhost:4566 S3_BUCKET=app-media-local \
	AWS_REGION=ap-southeast-5 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test S3_FORCE_PATH_STYLE=true \
	npm --prefix seed run seed

# ---------- Tests ----------
test: test-api test-sim test-mobile ## Run api unit, sim-worker and mobile tests

test-api: ## API unit tests
	npm --prefix services/api test

test-sim: ## sim-worker tests
	npm --prefix services/sim-worker test

test-mobile: ## Flutter unit + widget tests
	cd apps/mobile && $(FVM) flutter test

test-e2e: ## Backend e2e suite (Testcontainers; needs Docker)
	npm --prefix services/api run test:e2e

# ---------- Simulator ----------
sim: ## Play a sim-worker scenario: make sim SCENARIO=morning
	npm --prefix services/sim-worker run sim -- $(SCENARIO)

# ---------- Contract ----------
openapi: ## Regenerate packages/api-contract/openapi.json from the API
	npm --prefix services/api run openapi:generate

# ---------- Mobile ----------
mobile-run: ## Run the dev flavor on the emulator against the local stack
	cd apps/mobile && $(FVM) flutter run --flavor dev --dart-define-from-file=env/local.json

mobile-apk: ## Build the dev debug APK
	cd apps/mobile && $(FVM) flutter build apk --debug --flavor dev --dart-define-from-file=env/local.json

fake-bank: ## Build and install the 5 Fake Bank APKs on the connected device
	cd apps/fake_bank && ./gradlew assembleDebug
	@for f in $(FAKE_BANK_FLAVORS); do \
	  apk=$$(ls apps/fake_bank/app/build/outputs/apk/$$f/debug/*.apk 2>/dev/null | head -1); \
	  if [ -z "$$apk" ]; then echo "missing APK for flavor $$f"; exit 1; fi; \
	  echo "installing $$apk"; $(ADB) install -r "$$apk"; \
	done

adb-reverse: ## Forward device ports 3000, 4566, 7070 to the host (USB phone)
	$(ADB) reverse tcp:3000 tcp:3000
	$(ADB) reverse tcp:4566 tcp:4566
	$(ADB) reverse tcp:7070 tcp:7070
	$(ADB) reverse --list

grant-listener: ## Grant notification access to the dev app (no Settings screen)
	$(ADB) shell cmd notification allow_listener $(APP_ID_DEV)/$(LISTENER)

# ---------- Infra ----------
infra-synth: ## Build, test and synth the CDK app for dev (no AWS credentials needed)
	cd infra/cdk && npm ci && npm run build && npm test && npx cdk synth -c env=dev

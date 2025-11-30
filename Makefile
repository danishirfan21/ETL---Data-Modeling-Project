# ShopSphere Data Warehouse - Makefile
# Common commands for development and deployment

.PHONY: help setup postgres-setup postgres-load dbt-setup dbt-run dbt-test dbt-docs clean

# Default target
.DEFAULT_GOAL := help

# Variables
DB_NAME ?= shopsphere
DB_USER ?= postgres
DB_HOST ?= localhost
DB_PORT ?= 5432

help: ## Show this help message
	@echo "ShopSphere Data Warehouse - Available Commands"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

setup: postgres-setup dbt-setup ## Full setup (PostgreSQL + dbt)
	@echo "✓ Setup complete!"

# PostgreSQL commands
postgres-setup: ## Create PostgreSQL database and schema
	@echo "Creating PostgreSQL database..."
	-createdb -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) $(DB_NAME)
	psql -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) -d $(DB_NAME) -f postgres_schema/01_create_tables.sql
	@echo "✓ PostgreSQL setup complete"

postgres-load: ## Load sample data into PostgreSQL
	@echo "Loading sample data..."
	psql -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) -d $(DB_NAME) -f postgres_schema/02_insert_sample_data.sql
	@echo "✓ Sample data loaded"

postgres-drop: ## Drop PostgreSQL database
	@echo "Dropping database $(DB_NAME)..."
	dropdb -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) $(DB_NAME)
	@echo "✓ Database dropped"

postgres-reset: postgres-drop postgres-setup postgres-load ## Reset PostgreSQL database
	@echo "✓ Database reset complete"

# dbt commands
dbt-setup: ## Install dbt and dependencies
	@echo "Installing dbt..."
	pip install dbt-core dbt-bigquery dbt-postgres
	cd shopsphere_dbt && dbt deps
	@echo "✓ dbt setup complete"

dbt-debug: ## Test dbt connection
	cd shopsphere_dbt && dbt debug

dbt-run: ## Run all dbt models
	cd shopsphere_dbt && dbt run

dbt-run-full: ## Run all dbt models with full refresh
	cd shopsphere_dbt && dbt run --full-refresh

dbt-test: ## Run dbt tests
	cd shopsphere_dbt && dbt test

dbt-build: ## Run and test all dbt models
	cd shopsphere_dbt && dbt build

dbt-docs: ## Generate and serve dbt documentation
	cd shopsphere_dbt && dbt docs generate && dbt docs serve

dbt-clean: ## Clean dbt artifacts
	cd shopsphere_dbt && dbt clean

# Specific model commands
dbt-run-staging: ## Run staging models only
	cd shopsphere_dbt && dbt run --select tag:staging

dbt-run-intermediate: ## Run intermediate models only
	cd shopsphere_dbt && dbt run --select tag:intermediate

dbt-run-marts: ## Run mart models only
	cd shopsphere_dbt && dbt run --select tag:marts

dbt-run-dimensions: ## Run dimension models only
	cd shopsphere_dbt && dbt run --select tag:dimension

dbt-run-facts: ## Run fact models only
	cd shopsphere_dbt && dbt run --select tag:fact

# Development commands
format: ## Format SQL files (requires sqlfluff)
	sqlfluff fix shopsphere_dbt/models/

lint: ## Lint SQL files (requires sqlfluff)
	sqlfluff lint shopsphere_dbt/models/

# BigQuery commands
bq-setup: ## Create BigQuery datasets
	@echo "Creating BigQuery datasets..."
	bq mk --location=US --dataset $(GCP_PROJECT):shopsphere_dev
	bq mk --location=US --dataset $(GCP_PROJECT):shopsphere_prod
	@echo "✓ BigQuery datasets created"

# Utility commands
clean: dbt-clean ## Clean all build artifacts
	@echo "Cleaning build artifacts..."
	find . -type d -name "__pycache__" -exec rm -rf {} +
	find . -type f -name "*.pyc" -delete
	find . -type f -name "*.log" -delete
	@echo "✓ Clean complete"

validate: dbt-debug dbt-test ## Validate entire setup
	@echo "✓ Validation complete"

# End-to-end workflow
e2e: postgres-reset dbt-run dbt-test ## Run end-to-end workflow
	@echo "✓ End-to-end workflow complete"

# Quick development cycle
dev: dbt-run dbt-test ## Quick development cycle (run + test)
	@echo "✓ Development cycle complete"

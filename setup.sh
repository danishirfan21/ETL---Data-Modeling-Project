#!/bin/bash

# ShopSphere Data Warehouse - Quick Setup Script
# This script automates the initial setup of the data warehouse

set -e  # Exit on error

echo "========================================="
echo "ShopSphere Data Warehouse Setup"
echo "========================================="
echo ""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${YELLOW}ℹ${NC} $1"
}

# Check prerequisites
echo "Checking prerequisites..."

# Check PostgreSQL
if command -v psql &> /dev/null; then
    print_status "PostgreSQL is installed"
    psql --version
else
    print_error "PostgreSQL is not installed. Please install it first."
    exit 1
fi

# Check Python
if command -v python3 &> /dev/null; then
    print_status "Python 3 is installed"
    python3 --version
else
    print_error "Python 3 is not installed. Please install it first."
    exit 1
fi

# Check gcloud (optional)
if command -v gcloud &> /dev/null; then
    print_status "gcloud CLI is installed"
else
    print_info "gcloud CLI not found. You'll need it for BigQuery setup."
fi

echo ""

# PostgreSQL setup
echo "========================================="
echo "Step 1: PostgreSQL Setup"
echo "========================================="
echo ""

read -p "PostgreSQL database name (default: shopsphere): " DB_NAME
DB_NAME=${DB_NAME:-shopsphere}

read -p "PostgreSQL username (default: postgres): " DB_USER
DB_USER=${DB_USER:-postgres}

read -p "PostgreSQL host (default: localhost): " DB_HOST
DB_HOST=${DB_HOST:-localhost}

read -p "PostgreSQL port (default: 5432): " DB_PORT
DB_PORT=${DB_PORT:-5432}

echo ""
print_info "Creating database: $DB_NAME"

# Check if database exists
if psql -h $DB_HOST -p $DB_PORT -U $DB_USER -lqt | cut -d \| -f 1 | grep -qw $DB_NAME; then
    print_info "Database $DB_NAME already exists"
    read -p "Drop and recreate? (y/N): " RECREATE
    if [[ $RECREATE =~ ^[Yy]$ ]]; then
        psql -h $DB_HOST -p $DB_PORT -U $DB_USER -c "DROP DATABASE $DB_NAME;"
        psql -h $DB_HOST -p $DB_PORT -U $DB_USER -c "CREATE DATABASE $DB_NAME;"
        print_status "Database recreated"
    fi
else
    psql -h $DB_HOST -p $DB_PORT -U $DB_USER -c "CREATE DATABASE $DB_NAME;"
    print_status "Database created"
fi

# Load schema
print_info "Loading PostgreSQL schema..."
psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -f postgres_schema/01_create_tables.sql
print_status "Schema loaded"

# Load sample data
read -p "Load sample data? (Y/n): " LOAD_DATA
LOAD_DATA=${LOAD_DATA:-Y}
if [[ $LOAD_DATA =~ ^[Yy]$ ]]; then
    psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -f postgres_schema/02_insert_sample_data.sql
    print_status "Sample data loaded"
fi

echo ""

# dbt setup
echo "========================================="
echo "Step 2: dbt Setup"
echo "========================================="
echo ""

# Check if dbt is installed
if command -v dbt &> /dev/null; then
    print_status "dbt is installed"
    dbt --version
else
    print_info "Installing dbt..."
    pip3 install dbt-core dbt-bigquery dbt-postgres
    print_status "dbt installed"
fi

# Create dbt profile
echo ""
print_info "Setting up dbt profile..."

DBT_PROFILE_DIR="$HOME/.dbt"
mkdir -p $DBT_PROFILE_DIR

if [ -f "$DBT_PROFILE_DIR/profiles.yml" ]; then
    print_info "dbt profile already exists at $DBT_PROFILE_DIR/profiles.yml"
    read -p "Overwrite with template? (y/N): " OVERWRITE
    if [[ $OVERWRITE =~ ^[Yy]$ ]]; then
        cp shopsphere_dbt/profiles.yml.example $DBT_PROFILE_DIR/profiles.yml
        print_info "Please edit $DBT_PROFILE_DIR/profiles.yml with your credentials"
    fi
else
    cp shopsphere_dbt/profiles.yml.example $DBT_PROFILE_DIR/profiles.yml
    print_status "dbt profile template created at $DBT_PROFILE_DIR/profiles.yml"
    print_info "Please edit this file with your BigQuery credentials"
fi

# Install dbt packages
cd shopsphere_dbt
print_info "Installing dbt packages..."
dbt deps
print_status "dbt packages installed"

# Test dbt connection
echo ""
print_info "Testing dbt connection..."
if dbt debug; then
    print_status "dbt connection successful"
else
    print_error "dbt connection failed. Please check your profiles.yml"
fi

cd ..

echo ""

# BigQuery setup
echo "========================================="
echo "Step 3: BigQuery Setup (Optional)"
echo "========================================="
echo ""

read -p "Set up BigQuery now? (y/N): " SETUP_BQ
if [[ $SETUP_BQ =~ ^[Yy]$ ]]; then
    read -p "GCP Project ID: " GCP_PROJECT
    read -p "BigQuery dataset name (default: shopsphere_dev): " BQ_DATASET
    BQ_DATASET=${BQ_DATASET:-shopsphere_dev}

    print_info "Creating BigQuery dataset..."
    bq mk --location=US --dataset ${GCP_PROJECT}:${BQ_DATASET}
    print_status "BigQuery dataset created"

    print_info "For detailed BigQuery setup, see: bigquery_setup/BIGQUERY_SETUP.md"
else
    print_info "Skipping BigQuery setup. See bigquery_setup/BIGQUERY_SETUP.md for manual setup."
fi

echo ""

# Final steps
echo "========================================="
echo "Setup Complete!"
echo "========================================="
echo ""
print_status "PostgreSQL database created and populated"
print_status "dbt project configured"
echo ""
echo "Next steps:"
echo "  1. Edit ~/.dbt/profiles.yml with your BigQuery credentials"
echo "  2. Run 'cd shopsphere_dbt && dbt run' to build the data warehouse"
echo "  3. Run 'dbt test' to verify data quality"
echo "  4. Run 'dbt docs generate && dbt docs serve' to view documentation"
echo ""
echo "For detailed instructions, see README.md"
echo ""

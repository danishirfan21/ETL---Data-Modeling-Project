# BigQuery Setup and Data Loading Guide

This guide walks you through setting up BigQuery for the ShopSphere data warehouse and loading data from PostgreSQL.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [GCP Project Setup](#gcp-project-setup)
3. [BigQuery Dataset Creation](#bigquery-dataset-creation)
4. [Data Loading Methods](#data-loading-methods)
5. [Running dbt Models](#running-dbt-models)
6. [Verification](#verification)

---

## Prerequisites

### Required Tools
- Google Cloud Platform (GCP) account
- `gcloud` CLI installed
- `dbt-bigquery` adapter installed
- PostgreSQL source database with ShopSphere schema

### Install dbt-bigquery
```bash
pip install dbt-core dbt-bigquery dbt-postgres
```

### Verify Installation
```bash
dbt --version
gcloud --version
```

---

## GCP Project Setup

### 1. Create GCP Project
```bash
# Set project variables
export PROJECT_ID="shopsphere-analytics"
export REGION="us-central1"

# Create project (or use existing)
gcloud projects create $PROJECT_ID --name="ShopSphere Analytics"

# Set as active project
gcloud config set project $PROJECT_ID
```

### 2. Enable Required APIs
```bash
# Enable BigQuery API
gcloud services enable bigquery.googleapis.com

# Enable BigQuery Data Transfer API (for scheduled queries)
gcloud services enable bigquerydatatransfer.googleapis.com

# Enable Cloud Storage API (for data staging)
gcloud services enable storage-component.googleapis.com
```

### 3. Create Service Account
```bash
# Create service account
gcloud iam service-accounts create shopsphere-dbt \
    --description="Service account for dbt BigQuery" \
    --display-name="ShopSphere dbt"

# Grant BigQuery permissions
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:shopsphere-dbt@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/bigquery.admin"

# Download service account key
gcloud iam service-accounts keys create ~/shopsphere-dbt-key.json \
    --iam-account=shopsphere-dbt@${PROJECT_ID}.iam.gserviceaccount.com
```

### 4. Set Environment Variables
```bash
export GOOGLE_APPLICATION_CREDENTIALS=~/shopsphere-dbt-key.json
export DBT_BIGQUERY_KEYFILE=$GOOGLE_APPLICATION_CREDENTIALS
```

---

## BigQuery Dataset Creation

### Create Datasets for Different Environments

```bash
# Development environment
bq mk --location=$REGION --dataset ${PROJECT_ID}:shopsphere_dev

# Production environment
bq mk --location=$REGION --dataset ${PROJECT_ID}:shopsphere_prod

# Staging (for raw data from PostgreSQL)
bq mk --location=$REGION --dataset ${PROJECT_ID}:shopsphere_staging

# Test results
bq mk --location=$REGION --dataset ${PROJECT_ID}:test_results
```

### Set Dataset Descriptions
```bash
bq update --description "Development environment for ShopSphere data warehouse" \
    ${PROJECT_ID}:shopsphere_dev

bq update --description "Production environment for ShopSphere data warehouse" \
    ${PROJECT_ID}:shopsphere_prod
```

---

## Data Loading Methods

### Method 1: Direct PostgreSQL to BigQuery (Recommended for Small Datasets)

#### Using `bq load` with CSV Export

**Step 1: Export PostgreSQL tables to CSV**
```bash
# Create export directory
mkdir -p data_exports

# Export each table
psql -h localhost -U postgres -d shopsphere -c "\COPY customers TO 'data_exports/customers.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY products TO 'data_exports/products.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY categories TO 'data_exports/categories.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY orders TO 'data_exports/orders.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY order_items TO 'data_exports/order_items.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY payments TO 'data_exports/payments.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY reviews TO 'data_exports/reviews.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY shipping_addresses TO 'data_exports/shipping_addresses.csv' CSV HEADER"
psql -h localhost -U postgres -d shopsphere -c "\COPY inventory_transactions TO 'data_exports/inventory_transactions.csv' CSV HEADER"
```

**Step 2: Upload to Cloud Storage**
```bash
# Create GCS bucket
gsutil mb -l $REGION gs://${PROJECT_ID}-data-staging

# Upload CSV files
gsutil -m cp data_exports/*.csv gs://${PROJECT_ID}-data-staging/postgres_export/
```

**Step 3: Load into BigQuery**
```bash
# Load customers
bq load \
    --source_format=CSV \
    --skip_leading_rows=1 \
    --autodetect \
    ${PROJECT_ID}:shopsphere_staging.customers \
    gs://${PROJECT_ID}-data-staging/postgres_export/customers.csv

# Load products
bq load \
    --source_format=CSV \
    --skip_leading_rows=1 \
    --autodetect \
    ${PROJECT_ID}:shopsphere_staging.products \
    gs://${PROJECT_ID}-data-staging/postgres_export/products.csv

# Repeat for other tables...
```

### Method 2: Using Federated Queries (Direct PostgreSQL Connection)

**Step 1: Create External Connection**
```sql
-- In BigQuery Console, create external connection to PostgreSQL
-- Connection type: Cloud SQL for PostgreSQL
-- Instance: your-postgres-instance
-- Database: shopsphere
```

**Step 2: Query PostgreSQL Directly**
```sql
-- Example federated query
SELECT *
FROM EXTERNAL_QUERY(
  "projects/PROJECT_ID/locations/REGION/connections/postgres-connection",
  "SELECT * FROM customers;"
)
```

### Method 3: Using dbt with Source Configuration (Recommended)

This method is already configured in your dbt project. The staging models will handle the extraction.

---

## Running dbt Models

### 1. Configure dbt Profile

Update `~/.dbt/profiles.yml`:
```yaml
shopsphere:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: service-account
      project: shopsphere-analytics
      dataset: shopsphere_dev
      threads: 4
      timeout_seconds: 300
      location: US
      keyfile: /path/to/shopsphere-dbt-key.json
```

### 2. Test Connection
```bash
cd shopsphere_dbt
dbt debug
```

### 3. Run Full Refresh (Initial Load)
```bash
# Install dbt dependencies
dbt deps

# Run all models
dbt run --full-refresh

# Run tests
dbt test

# Generate documentation
dbt docs generate
dbt docs serve
```

### 4. Incremental Runs (Daily Updates)
```bash
# Run only changed models
dbt run

# Run specific models
dbt run --select tag:staging
dbt run --select tag:marts

# Run with tests
dbt build
```

### 5. Run Specific Fact/Dimension Tables
```bash
# Build date dimension
dbt run --select dim_date

# Build customer dimension
dbt run --select dim_customer

# Build all dimensions
dbt run --select tag:dimension

# Build sales fact
dbt run --select fact_sales

# Build all facts
dbt run --select tag:fact
```

---

## Verification

### Check Dataset Creation
```bash
# List datasets
bq ls

# List tables in dataset
bq ls ${PROJECT_ID}:shopsphere_dev
```

### Verify Data Loading
```sql
-- Check row counts
SELECT
  'dim_customer' as table_name,
  COUNT(*) as row_count
FROM `shopsphere_dev.dim_customer`
UNION ALL
SELECT 'dim_product', COUNT(*) FROM `shopsphere_dev.dim_product`
UNION ALL
SELECT 'dim_date', COUNT(*) FROM `shopsphere_dev.dim_date`
UNION ALL
SELECT 'dim_location', COUNT(*) FROM `shopsphere_dev.dim_location`
UNION ALL
SELECT 'fact_sales', COUNT(*) FROM `shopsphere_dev.fact_sales`
UNION ALL
SELECT 'fact_inventory', COUNT(*) FROM `shopsphere_dev.fact_inventory`;
```

### Verify Partitioning and Clustering
```sql
-- Check table metadata
SELECT
  table_name,
  partition_columns,
  clustering_columns,
  row_count,
  size_bytes / 1024 / 1024 as size_mb
FROM
  `shopsphere_dev.INFORMATION_SCHEMA.PARTITIONS`
WHERE
  table_name IN ('fact_sales', 'fact_inventory')
ORDER BY
  table_name;
```

### Sample Data Queries
```sql
-- Total sales by customer segment
SELECT
  c.customer_segment,
  COUNT(DISTINCT f.order_id) as total_orders,
  SUM(f.quantity) as total_units,
  SUM(f.net_revenue) as total_revenue,
  AVG(f.profit_margin_pct) as avg_profit_margin
FROM
  `shopsphere_dev.fact_sales` f
JOIN
  `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
WHERE
  c.is_current = TRUE
GROUP BY
  c.customer_segment
ORDER BY
  total_revenue DESC;

-- Monthly sales trend
SELECT
  d.year,
  d.month_name,
  COUNT(DISTINCT f.order_id) as orders,
  SUM(f.net_revenue) as revenue,
  SUM(f.profit_amount) as profit
FROM
  `shopsphere_dev.fact_sales` f
JOIN
  `shopsphere_dev.dim_date` d ON f.order_date_key = d.date_key
GROUP BY
  d.year, d.month, d.month_name
ORDER BY
  d.year, d.month;
```

---

## Scheduled Refreshes

### Set Up Scheduled Queries
```bash
# Create scheduled query for daily refresh
bq query \
  --use_legacy_sql=false \
  --schedule='every 24 hours' \
  --display_name='Daily dbt Run' \
  --target_dataset='shopsphere_prod' \
  'CALL `shopsphere_prod.refresh_warehouse`()'
```

### Alternative: Cloud Composer / Airflow
For production, consider using Cloud Composer to orchestrate dbt runs:

```python
# Example Airflow DAG
from airflow.providers.google.cloud.operators.bigquery import BigQueryExecuteQueryOperator
from airflow.operators.bash import BashOperator

dbt_run = BashOperator(
    task_id='dbt_run',
    bash_command='cd /path/to/dbt && dbt run --profiles-dir .',
    dag=dag
)
```

---

## Cost Optimization

### 1. Enable Cost Controls
```bash
# Set maximum bytes billed for dev environment
bq update --maximum_bytes_billed=10000000000 ${PROJECT_ID}:shopsphere_dev
```

### 2. Monitor Costs
```sql
-- Query to check table storage costs
SELECT
  table_schema,
  table_name,
  size_bytes / 1024 / 1024 / 1024 as size_gb,
  size_bytes / 1024 / 1024 / 1024 * 0.02 as monthly_storage_cost_usd
FROM
  `shopsphere_dev.INFORMATION_SCHEMA.TABLES`
ORDER BY
  size_gb DESC;
```

### 3. Use Query Caching
```sql
-- BigQuery automatically caches query results for 24 hours
-- Use cached results when possible by not changing queries
```

---

## Troubleshooting

### Issue: dbt Connection Error
```bash
# Check service account permissions
gcloud projects get-iam-policy $PROJECT_ID \
  --flatten="bindings[].members" \
  --filter="bindings.members:serviceAccount:shopsphere-dbt*"

# Verify keyfile path
echo $DBT_BIGQUERY_KEYFILE
cat $DBT_BIGQUERY_KEYFILE | jq .
```

### Issue: Quota Exceeded
```bash
# Check current quotas
gcloud compute project-info describe --project=$PROJECT_ID

# Request quota increase in GCP Console
```

### Issue: Data Loading Fails
```bash
# Check BigQuery job history
bq ls -j -a -n 50

# Get detailed job info
bq show -j <job_id>
```

---

## Next Steps

1. Set up monitoring and alerting
2. Configure backup and disaster recovery
3. Implement data quality tests
4. Create BI dashboards (Looker, Tableau, etc.)
5. Set up CI/CD for dbt models
6. Implement row-level security if needed

---

## Resources

- [BigQuery Documentation](https://cloud.google.com/bigquery/docs)
- [dbt-bigquery Adapter](https://docs.getdbt.com/reference/warehouse-setups/bigquery-setup)
- [BigQuery Best Practices](https://cloud.google.com/bigquery/docs/best-practices)
- [Cost Optimization Guide](https://cloud.google.com/bigquery/docs/best-practices-costs)

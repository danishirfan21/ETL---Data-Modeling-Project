# ShopSphere Data Warehouse - Quick Reference

A quick reference guide for common tasks and commands.

---

## Quick Start (5 Minutes)

```bash
# 1. Setup PostgreSQL
createdb shopsphere
psql -d shopsphere -f postgres_schema/01_create_tables.sql
psql -d shopsphere -f postgres_schema/02_insert_sample_data.sql

# 2. Install dbt
pip install dbt-core dbt-bigquery

# 3. Configure dbt
cp shopsphere_dbt/profiles.yml.example ~/.dbt/profiles.yml
# Edit ~/.dbt/profiles.yml with your credentials

# 4. Run dbt
cd shopsphere_dbt
dbt deps
dbt run
dbt test
dbt docs serve
```

---

## PostgreSQL Commands

### Database Management
```bash
# Create database
createdb shopsphere

# Drop database
dropdb shopsphere

# Connect to database
psql -d shopsphere

# List tables
psql -d shopsphere -c "\dt"

# Describe table
psql -d shopsphere -c "\d customers"
```

### Load Data
```bash
# Load schema
psql -d shopsphere -f postgres_schema/01_create_tables.sql

# Load sample data
psql -d shopsphere -f postgres_schema/02_insert_sample_data.sql

# Export data
psql -d shopsphere -c "\COPY customers TO 'customers.csv' CSV HEADER"
```

### Common Queries
```sql
-- Check row counts
SELECT 'customers' as table_name, COUNT(*) FROM customers
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items;

-- Recent orders
SELECT * FROM orders ORDER BY order_date DESC LIMIT 10;

-- Top customers
SELECT
    c.customer_id,
    c.email,
    COUNT(o.order_id) as order_count,
    SUM(o.total_amount) as total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.email
ORDER BY total_spent DESC
LIMIT 10;
```

---

## BigQuery Commands

### Setup
```bash
# Set project
gcloud config set project shopsphere-analytics

# Create dataset
bq mk --location=US shopsphere_dev

# List datasets
bq ls

# List tables
bq ls shopsphere_dev

# Describe table
bq show shopsphere_dev.fact_sales
```

### Query
```bash
# Run query
bq query --use_legacy_sql=false "SELECT COUNT(*) FROM shopsphere_dev.fact_sales"

# Export to CSV
bq extract --destination_format=CSV shopsphere_dev.fact_sales gs://bucket/export.csv
```

---

## dbt Commands

### Setup & Configuration
```bash
# Install dbt
pip install dbt-core dbt-bigquery dbt-postgres

# Install packages
dbt deps

# Test connection
dbt debug
```

### Building Models
```bash
# Run all models
dbt run

# Full refresh
dbt run --full-refresh

# Run specific model
dbt run --select dim_customer

# Run model and dependencies
dbt run --select +fact_sales

# Run changed models only
dbt run --select state:modified+
```

### Testing
```bash
# Run all tests
dbt test

# Test specific model
dbt test --select dim_customer

# Test sources
dbt test --select source:*
```

### Documentation
```bash
# Generate docs
dbt docs generate

# Serve docs (opens browser)
dbt docs serve

# Serve on custom port
dbt docs serve --port 8001
```

### Model Selection
```bash
# By tag
dbt run --select tag:staging
dbt run --select tag:dimension
dbt run --select tag:fact

# By directory
dbt run --select models/staging
dbt run --select models/marts/sales

# By pattern
dbt run --select stg_*
dbt run --select *customer*
```

### Advanced
```bash
# Compile without running
dbt compile

# Run specific number of threads
dbt run --threads 8

# Run with vars
dbt run --vars '{"high_value_threshold": 5000}'

# Clean artifacts
dbt clean

# List available models
dbt list

# Show compiled SQL
dbt show --select dim_customer
```

---

## Makefile Commands

```bash
# Setup
make setup              # Full setup (PostgreSQL + dbt)
make postgres-setup     # Create PostgreSQL database
make postgres-load      # Load sample data
make dbt-setup          # Install dbt and dependencies

# Development
make dbt-run            # Run all dbt models
make dbt-run-full       # Run with full refresh
make dbt-test           # Run tests
make dbt-docs           # Generate and serve documentation

# Specific layers
make dbt-run-staging    # Run staging models
make dbt-run-intermediate  # Run intermediate models
make dbt-run-marts      # Run marts
make dbt-run-dimensions # Run dimensions
make dbt-run-facts      # Run facts

# Utilities
make clean              # Clean artifacts
make validate           # Validate setup
make e2e                # End-to-end workflow
make dev                # Quick dev cycle (run + test)
```

---

## Common Queries

### Sales Analysis
```sql
-- Top products by revenue
SELECT
  p.product_name,
  p.category_name,
  SUM(f.net_revenue) as revenue,
  SUM(f.quantity) as units
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_product` p ON f.product_key = p.product_key
WHERE p.is_current = TRUE
GROUP BY 1, 2
ORDER BY revenue DESC
LIMIT 10;

-- Revenue by customer segment
SELECT
  c.customer_segment,
  COUNT(DISTINCT f.order_id) as orders,
  SUM(f.net_revenue) as revenue,
  AVG(f.profit_margin_pct) as avg_margin
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
WHERE c.is_current = TRUE
GROUP BY 1
ORDER BY revenue DESC;

-- Monthly sales trend
SELECT
  d.year,
  d.month_name,
  COUNT(DISTINCT f.order_id) as orders,
  SUM(f.net_revenue) as revenue
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_date` d ON f.order_date_key = d.date_key
GROUP BY 1, 2, d.month
ORDER BY 1, d.month;
```

### Customer Analysis
```sql
-- Customer lifetime value
SELECT
  c.customer_id,
  c.full_name,
  c.customer_segment,
  COUNT(DISTINCT f.order_id) as total_orders,
  SUM(f.net_revenue) as lifetime_value,
  AVG(f.net_revenue) as avg_order_value
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
WHERE c.is_current = TRUE
GROUP BY 1, 2, 3
ORDER BY lifetime_value DESC
LIMIT 50;

-- New vs returning customers
SELECT
  CASE
    WHEN c.customer_tenure_days <= 30 THEN 'New'
    WHEN c.customer_tenure_days <= 365 THEN 'Active'
    ELSE 'Loyal'
  END as customer_type,
  COUNT(DISTINCT c.customer_key) as customers,
  SUM(f.net_revenue) as revenue
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
WHERE c.is_current = TRUE
GROUP BY 1;
```

### Inventory Analysis
```sql
-- Current stock levels
SELECT
  p.product_name,
  p.category_name,
  SUM(f.quantity_change) as current_stock,
  p.unit_price * SUM(f.quantity_change) as stock_value
FROM `shopsphere_dev.fact_inventory` f
JOIN `shopsphere_dev.dim_product` p ON f.product_key = p.product_key
WHERE p.is_current = TRUE
GROUP BY 1, 2, p.unit_price
HAVING SUM(f.quantity_change) > 0
ORDER BY stock_value DESC;
```

---

## File Locations

### PostgreSQL
- Schema: `postgres_schema/01_create_tables.sql`
- Sample data: `postgres_schema/02_insert_sample_data.sql`

### dbt
- Project config: `shopsphere_dbt/dbt_project.yml`
- Profile: `~/.dbt/profiles.yml`
- Models: `shopsphere_dbt/models/`
- Tests: `shopsphere_dbt/tests/`

### Documentation
- Main README: `README.md`
- Warehouse design: `warehouse_schema/dimensional_model.md`
- BigQuery setup: `bigquery_setup/BIGQUERY_SETUP.md`
- Performance: `docs/PERFORMANCE_OPTIMIZATION.md`
- Overview: `PROJECT_OVERVIEW.md`

---

## Environment Variables

```bash
# PostgreSQL
export PGDATABASE=shopsphere
export PGUSER=postgres
export PGHOST=localhost
export PGPORT=5432

# BigQuery
export GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json
export GCP_PROJECT=shopsphere-analytics

# dbt
export DBT_PROFILES_DIR=~/.dbt
```

---

## Troubleshooting

### PostgreSQL Connection Issues
```bash
# Check if PostgreSQL is running
pg_isready

# Start PostgreSQL
pg_ctl -D /usr/local/var/postgres start

# Check logs
tail -f /usr/local/var/postgres/server.log
```

### dbt Issues
```bash
# Clear cache
dbt clean

# Reinstall packages
rm -rf dbt_packages/
dbt deps

# Check connection
dbt debug --profiles-dir ~/.dbt

# Verbose output
dbt run --debug
```

### BigQuery Issues
```bash
# Test authentication
gcloud auth application-default login

# Check current project
gcloud config get-value project

# Verify service account
gcloud auth list
```

---

## Performance Tips

### PostgreSQL
- Add indexes on frequently filtered columns
- Use EXPLAIN ANALYZE to check query plans
- Run VACUUM ANALYZE regularly
- Consider partitioning for large tables

### BigQuery
- Always filter on partition column (date)
- Use clustering columns in WHERE clause
- Select only needed columns
- Preview data with LIMIT during development

### dbt
- Use incremental models for large tables
- Run specific models during development
- Increase threads for parallel execution
- Use ephemeral models for CTEs

---

## Testing Checklist

```bash
# 1. Source data loaded
psql -d shopsphere -c "SELECT COUNT(*) FROM customers;"

# 2. dbt connection works
cd shopsphere_dbt && dbt debug

# 3. Models build successfully
dbt run

# 4. Tests pass
dbt test

# 5. Documentation generates
dbt docs generate

# 6. Query warehouse
bq query --use_legacy_sql=false \
  "SELECT COUNT(*) FROM shopsphere_dev.fact_sales"
```

---

## Daily Development Workflow

```bash
# 1. Pull latest changes
git pull origin main

# 2. Make changes to models
# Edit files in shopsphere_dbt/models/

# 3. Run changed models
make dev  # Runs dbt run + test

# 4. Check documentation
make dbt-docs

# 5. Commit changes
git add .
git commit -m "Updated fact_sales model"
git push origin main
```

---

## Production Deployment

```bash
# 1. Switch to prod target
export DBT_TARGET=prod

# 2. Run full refresh
dbt run --full-refresh --target prod

# 3. Run tests
dbt test --target prod

# 4. Generate documentation
dbt docs generate --target prod

# 5. Tag release
git tag -a v1.0.0 -m "Production release"
git push origin v1.0.0
```

---

## Keyboard Shortcuts (dbt Docs)

- `s` - Search
- `g` - Toggle graph
- `k` - Keyboard shortcuts
- `↑` `↓` - Navigate results
- `Enter` - Open selected
- `Esc` - Close modals

---

## Support

- Documentation: See `README.md`
- Issues: Check `docs/` folder
- Help: `dbt --help`
- Version: `dbt --version`

---

**Quick tip:** Bookmark this file for easy reference during development!

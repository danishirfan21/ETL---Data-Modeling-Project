# Performance Optimization Guide

This guide covers performance optimization strategies for both PostgreSQL (source OLTP) and BigQuery (target data warehouse).

## Table of Contents
1. [PostgreSQL Optimizations](#postgresql-optimizations)
2. [BigQuery Optimizations](#bigquery-optimizations)
3. [dbt Performance](#dbt-performance)
4. [ETL Pipeline Optimization](#etl-pipeline-optimization)
5. [Monitoring and Benchmarking](#monitoring-and-benchmarking)

---

## PostgreSQL Optimizations

### 1. Indexing Strategy

#### Primary Indexes (Already Implemented)
All tables have primary key indexes on `_id` columns for fast lookups.

#### Secondary Indexes for Common Query Patterns
```sql
-- Customer lookups
CREATE INDEX idx_customers_email ON customers(email);
CREATE INDEX idx_customers_segment ON customers(customer_segment);
CREATE INDEX idx_customers_registration_date ON customers(registration_date);

-- Product searches
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_sku ON products(sku);
CREATE INDEX idx_products_brand ON products(brand);
CREATE INDEX idx_products_active ON products(is_active);

-- Order processing
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_date ON orders(order_date);
CREATE INDEX idx_orders_status ON orders(order_status);

-- Order items joins
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id);

-- Payment lookups
CREATE INDEX idx_payments_order ON payments(order_id);
CREATE INDEX idx_payments_date ON payments(payment_date);

-- Inventory tracking
CREATE INDEX idx_inventory_product ON inventory_transactions(product_id);
CREATE INDEX idx_inventory_date ON inventory_transactions(transaction_date);
```

#### Composite Indexes for Multi-Column Queries
```sql
-- Orders by customer and date
CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date);

-- Products by category and active status
CREATE INDEX idx_products_category_active ON products(category_id, is_active);

-- Order items by order and product (for joins)
CREATE INDEX idx_order_items_order_product ON order_items(order_id, product_id);
```

#### Covering Indexes for Common Queries
```sql
-- Cover frequent customer queries
CREATE INDEX idx_customers_segment_points ON customers(customer_segment)
    INCLUDE (loyalty_points, email, first_name, last_name);

-- Cover product catalog queries
CREATE INDEX idx_products_active_price ON products(is_active)
    INCLUDE (product_name, unit_price, brand, category_id);
```

### 2. Partitioning Strategy

#### Range Partitioning on Orders Table
```sql
-- Partition orders by month for faster time-based queries
CREATE TABLE orders_partitioned (
    LIKE orders INCLUDING ALL
) PARTITION BY RANGE (order_date);

-- Create monthly partitions
CREATE TABLE orders_2024_01 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

CREATE TABLE orders_2024_02 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');

-- Continue for other months...
```

#### List Partitioning on Order Status
```sql
-- Partition by order status for operational queries
CREATE TABLE orders_by_status (
    LIKE orders INCLUDING ALL
) PARTITION BY LIST (order_status);

CREATE TABLE orders_pending PARTITION OF orders_by_status
    FOR VALUES IN ('pending');

CREATE TABLE orders_processing PARTITION OF orders_by_status
    FOR VALUES IN ('processing');

CREATE TABLE orders_shipped PARTITION OF orders_by_status
    FOR VALUES IN ('shipped');

CREATE TABLE orders_delivered PARTITION OF orders_by_status
    FOR VALUES IN ('delivered');

CREATE TABLE orders_cancelled PARTITION OF orders_by_status
    FOR VALUES IN ('cancelled');
```

### 3. Query Optimization

#### Use EXPLAIN ANALYZE
```sql
-- Analyze query performance
EXPLAIN ANALYZE
SELECT
    c.customer_segment,
    COUNT(DISTINCT o.order_id) as order_count,
    SUM(o.total_amount) as total_revenue
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_date >= '2024-01-01'
GROUP BY c.customer_segment;
```

#### Optimize JOIN Order
```sql
-- BAD: Large table first
SELECT *
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_date = '2024-01-15';

-- GOOD: Filter first, then join
SELECT *
FROM (
    SELECT * FROM orders WHERE order_date = '2024-01-15'
) o
JOIN order_items oi ON o.order_id = oi.order_id;
```

#### Use Appropriate JOIN Types
```sql
-- Use EXISTS instead of IN for large subqueries
-- BAD
SELECT * FROM customers
WHERE customer_id IN (
    SELECT DISTINCT customer_id FROM orders WHERE order_date >= '2024-01-01'
);

-- GOOD
SELECT c.* FROM customers c
WHERE EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
    AND o.order_date >= '2024-01-01'
);
```

### 4. Vacuum and Analyze

#### Regular Maintenance Schedule
```sql
-- Manual vacuum (usually automatic)
VACUUM ANALYZE customers;
VACUUM ANALYZE orders;
VACUUM ANALYZE order_items;

-- Full vacuum (requires table lock)
VACUUM FULL ANALYZE customers;
```

#### Auto-Vacuum Configuration
```sql
-- In postgresql.conf or ALTER TABLE
ALTER TABLE orders SET (
    autovacuum_vacuum_scale_factor = 0.1,
    autovacuum_analyze_scale_factor = 0.05
);
```

### 5. Connection Pooling

#### Use PgBouncer
```ini
# pgbouncer.ini
[databases]
shopsphere = host=localhost port=5432 dbname=shopsphere

[pgbouncer]
listen_port = 6432
listen_addr = *
auth_type = md5
auth_file = /etc/pgbouncer/userlist.txt
pool_mode = transaction
max_client_conn = 1000
default_pool_size = 25
```

### 6. Configuration Tuning

#### postgresql.conf Recommendations
```conf
# Memory settings
shared_buffers = 4GB              # 25% of total RAM
effective_cache_size = 12GB       # 50-75% of total RAM
work_mem = 64MB                   # Per query operation
maintenance_work_mem = 1GB        # For vacuum, index creation

# Query planner
random_page_cost = 1.1            # For SSD storage
effective_io_concurrency = 200    # For SSD

# Write-ahead log
wal_buffers = 16MB
checkpoint_completion_target = 0.9
max_wal_size = 2GB

# Parallelism
max_worker_processes = 8
max_parallel_workers_per_gather = 4
max_parallel_workers = 8
```

---

## BigQuery Optimizations

### 1. Partitioning Strategy

#### Time-Based Partitioning (Already Implemented)
```sql
-- fact_sales partitioned by order_date
-- Configured in dbt model config:
{{
  config(
    partition_by={
      "field": "order_date",
      "data_type": "timestamp",
      "granularity": "day"
    }
  )
}}
```

#### Integer Range Partitioning
```sql
-- Partition by customer_key ranges
CREATE TABLE fact_sales_by_customer
PARTITION BY RANGE_BUCKET(customer_key, GENERATE_ARRAY(0, 1000000, 10000))
AS SELECT * FROM fact_sales;
```

#### Partition Expiration for Cost Savings
```sql
-- Set partition expiration (e.g., 2 years)
ALTER TABLE fact_sales
SET OPTIONS (
    partition_expiration_days = 730
);
```

### 2. Clustering Strategy

#### Multi-Column Clustering (Already Implemented)
```sql
-- fact_sales clustered by customer_key, product_key, order_status
-- Configured in dbt:
{{
  config(
    cluster_by=['customer_key', 'product_key', 'order_status']
  )
}}
```

#### Clustering Best Practices
- **First column**: Most frequently filtered (e.g., customer_key)
- **Second column**: Second most filtered (e.g., product_key)
- **Third column**: Used in GROUP BY (e.g., order_status)
- **Maximum**: 4 clustering columns

#### Re-clustering Monitoring
```sql
-- Check if table needs re-clustering
SELECT
  table_name,
  total_logical_bytes,
  total_billable_bytes,
  total_billable_bytes / total_logical_bytes as clustering_ratio
FROM
  `project.dataset.INFORMATION_SCHEMA.TABLE_STORAGE`
WHERE
  table_name = 'fact_sales'
  AND clustering_ratio > 1.1;  -- Needs re-clustering if > 1.1
```

### 3. Query Optimization

#### Use Partition Pruning
```sql
-- BAD: Scans all partitions
SELECT * FROM fact_sales
WHERE customer_key = 123;

-- GOOD: Filters by partition column first
SELECT * FROM fact_sales
WHERE order_date BETWEEN '2024-01-01' AND '2024-01-31'
  AND customer_key = 123;
```

#### Use Clustering Columns in WHERE Clause
```sql
-- Leverages clustering for efficient filtering
SELECT
  SUM(net_revenue) as total_revenue
FROM
  fact_sales
WHERE
  customer_key IN (100, 200, 300)  -- First clustering column
  AND product_key = 50             -- Second clustering column
  AND order_status = 'delivered';  -- Third clustering column
```

#### Denormalize for Performance
```sql
-- Pre-join frequently used dimensions into fact table
CREATE OR REPLACE TABLE fact_sales_denormalized AS
SELECT
  f.*,
  c.customer_segment,
  c.customer_name,
  p.product_name,
  p.category_name,
  d.year,
  d.month_name
FROM fact_sales f
JOIN dim_customer c ON f.customer_key = c.customer_key
JOIN dim_product p ON f.product_key = p.product_key
JOIN dim_date d ON f.order_date_key = d.date_key;
```

### 4. Materialized Views

#### Create Aggregate Tables
```sql
-- Pre-aggregate daily sales by customer segment
CREATE MATERIALIZED VIEW mv_daily_sales_by_segment
PARTITION BY DATE(order_date)
CLUSTER BY customer_segment
AS
SELECT
  DATE(f.order_date) as order_date,
  c.customer_segment,
  COUNT(DISTINCT f.order_id) as order_count,
  SUM(f.quantity) as total_units,
  SUM(f.net_revenue) as total_revenue,
  AVG(f.profit_margin_pct) as avg_margin
FROM
  fact_sales f
JOIN
  dim_customer c ON f.customer_key = c.customer_key
GROUP BY
  1, 2;
```

### 5. Cost Optimization

#### Use Approximate Aggregation
```sql
-- BAD: Exact count (expensive)
SELECT COUNT(DISTINCT customer_key)
FROM fact_sales
WHERE order_date >= '2024-01-01';

-- GOOD: Approximate count (95% accuracy, much faster)
SELECT APPROX_COUNT_DISTINCT(customer_key)
FROM fact_sales
WHERE order_date >= '2024-01-01';
```

#### Limit Column Selection
```sql
-- BAD: Scans all columns
SELECT *
FROM fact_sales
WHERE order_date = '2024-01-15';

-- GOOD: Only select needed columns
SELECT
  order_id,
  customer_key,
  product_key,
  net_revenue
FROM
  fact_sales
WHERE
  order_date = '2024-01-15';
```

#### Use Table Sampling for Exploration
```sql
-- Sample 10% of data for faster exploration
SELECT *
FROM fact_sales
TABLESAMPLE SYSTEM (10 PERCENT)
WHERE order_date >= '2024-01-01';
```

### 6. BigQuery Slot Management

#### Monitor Slot Usage
```sql
-- Check slot utilization
SELECT
  project_id,
  job_id,
  user_email,
  total_slot_ms / 1000 as total_slot_seconds,
  total_bytes_processed / 1024 / 1024 / 1024 as gb_processed
FROM
  `region-us`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
WHERE
  creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 DAY)
ORDER BY
  total_slot_ms DESC
LIMIT 100;
```

#### Use Reservations for Predictable Costs
```bash
# Create BigQuery reservation (flat-rate pricing)
bq mk \
  --reservation \
  --location=US \
  --slots=500 \
  shopsphere_reservation

# Assign to project
bq mk \
  --reservation_assignment \
  --reservation_id=shopsphere_reservation \
  --job_type=QUERY \
  --assignee_id=project:shopsphere-analytics \
  --assignee_type=PROJECT
```

---

## dbt Performance

### 1. Incremental Models

#### Configure Incremental Strategy
```sql
{{
  config(
    materialized='incremental',
    unique_key='order_item_id',
    incremental_strategy='merge',
    partition_by={
      "field": "order_date",
      "data_type": "timestamp",
      "granularity": "day"
    }
  )
}}

SELECT * FROM {{ ref('int_orders_enriched') }}

{% if is_incremental() %}
  WHERE order_date >= (SELECT MAX(order_date) FROM {{ this }})
{% endif %}
```

### 2. Model Selection

#### Run Only Changed Models
```bash
# Run only modified models and downstream dependencies
dbt run --select state:modified+

# Run specific tags
dbt run --select tag:staging
dbt run --select tag:fact

# Exclude models
dbt run --exclude tag:slow
```

### 3. Parallel Execution

#### Configure Threads
```yaml
# profiles.yml
shopsphere:
  target: prod
  outputs:
    prod:
      type: bigquery
      threads: 8  # Increase for parallel execution
      # ... other config
```

### 4. Ephemeral Models for CTEs

#### Use Ephemeral for Intermediate Steps
```sql
-- models/intermediate/int_customer_orders.sql
{{
  config(
    materialized='ephemeral'  -- Compiled as CTE, not separate table
  )
}}

SELECT
  customer_id,
  COUNT(*) as order_count,
  SUM(total_amount) as lifetime_value
FROM {{ ref('stg_postgres__orders') }}
GROUP BY customer_id
```

---

## ETL Pipeline Optimization

### 1. Incremental Extraction

#### Use Change Data Capture (CDC)
```sql
-- PostgreSQL: Use updated_at for incremental loads
SELECT *
FROM orders
WHERE updated_at >= '{{ var("last_run_timestamp") }}'
```

#### Use Logical Replication
```bash
# Enable logical replication in PostgreSQL
# postgresql.conf
wal_level = logical
max_replication_slots = 10

# Create publication
CREATE PUBLICATION shopsphere_pub FOR ALL TABLES;

# Subscribe from target system
CREATE SUBSCRIPTION shopsphere_sub
CONNECTION 'host=source_host dbname=shopsphere'
PUBLICATION shopsphere_pub;
```

### 2. Batch Sizing

#### Optimize Batch Size
```python
# Example ETL script
BATCH_SIZE = 10000  # Tune based on your data volume

def extract_orders_batch(offset, limit):
    query = f"""
        SELECT * FROM orders
        ORDER BY order_id
        LIMIT {limit} OFFSET {offset}
    """
    return execute_query(query)

# Process in batches
for i in range(0, total_rows, BATCH_SIZE):
    batch = extract_orders_batch(i, BATCH_SIZE)
    load_to_bigquery(batch)
```

### 3. Parallel Processing

#### Use Multiprocessing
```python
from multiprocessing import Pool

def process_table(table_name):
    extract_and_load(table_name)

# Process tables in parallel
tables = ['customers', 'orders', 'products', 'order_items']
with Pool(processes=4) as pool:
    pool.map(process_table, tables)
```

---

## Monitoring and Benchmarking

### 1. PostgreSQL Monitoring

#### pg_stat_statements Extension
```sql
-- Enable extension
CREATE EXTENSION pg_stat_statements;

-- View slow queries
SELECT
  query,
  calls,
  total_exec_time / 1000 as total_seconds,
  mean_exec_time / 1000 as avg_seconds,
  stddev_exec_time / 1000 as stddev_seconds
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 20;
```

#### Monitor Index Usage
```sql
-- Find unused indexes
SELECT
  schemaname,
  tablename,
  indexname,
  idx_scan,
  idx_tup_read,
  idx_tup_fetch
FROM pg_stat_user_indexes
WHERE idx_scan = 0
  AND schemaname = 'public'
ORDER BY tablename;
```

### 2. BigQuery Monitoring

#### Query Execution Stats
```sql
-- Analyze query performance
SELECT
  job_id,
  user_email,
  query,
  total_bytes_processed / 1024 / 1024 / 1024 as gb_processed,
  total_slot_ms / 1000 as slot_seconds,
  TIMESTAMP_DIFF(end_time, start_time, SECOND) as duration_seconds
FROM
  `region-us`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
WHERE
  creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 7 DAY)
  AND state = 'DONE'
ORDER BY
  total_slot_ms DESC
LIMIT 50;
```

### 3. dbt Monitoring

#### dbt Run Results
```bash
# Generate dbt artifacts
dbt run --log-format json

# Analyze model timing
dbt run-operation print_profile_docs
```

#### dbt Cloud Monitoring (if using dbt Cloud)
- Track model execution time
- Monitor data freshness
- Alert on test failures

---

## Performance Benchmarks

### Target Metrics
- **PostgreSQL query response**: < 100ms for simple queries, < 2s for complex
- **BigQuery scan costs**: < $1 per TB for optimized queries
- **dbt full run**: < 15 minutes for complete warehouse refresh
- **dbt incremental**: < 5 minutes for daily updates
- **Data freshness**: < 24 hours lag from source to warehouse

### Regular Performance Tests
```bash
# Run benchmarks monthly
./scripts/run_performance_tests.sh

# Monitor query costs
./scripts/analyze_bigquery_costs.sh

# Check table sizes and growth
./scripts/monitor_storage.sh
```

---

## Conclusion

Performance optimization is an ongoing process. Regular monitoring, testing, and tuning based on actual usage patterns will yield the best results. Focus on:

1. Proper indexing and partitioning
2. Query optimization
3. Cost-effective BigQuery usage
4. Efficient ETL pipelines
5. Regular monitoring and adjustment

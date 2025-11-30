# ShopSphere E-Commerce Data Warehouse

![Project Status](https://img.shields.io/badge/status-active-success.svg)
![License](https://img.shields.io/badge/license-MIT-blue.svg)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15+-blue.svg)
![BigQuery](https://img.shields.io/badge/BigQuery-enabled-blue.svg)
![dbt](https://img.shields.io/badge/dbt-1.7+-orange.svg)

A complete data engineering portfolio project demonstrating a production-ready ETL pipeline from PostgreSQL to BigQuery using dbt for transformation and dimensional modeling.

## Table of Contents
- [Overview](#overview)
- [Architecture](#architecture)
- [Business Scenario](#business-scenario)
- [Data Model](#data-model)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Quick Start](#quick-start)
- [Detailed Setup](#detailed-setup)
- [Usage](#usage)
- [Performance Optimization](#performance-optimization)
- [Testing](#testing)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

ShopSphere is a comprehensive data warehouse solution for an e-commerce platform, showcasing best practices in:

- ✅ **Normalized OLTP Schema** (PostgreSQL)
- ✅ **Dimensional Modeling** (Kimball methodology)
- ✅ **Star Schema Design** with Facts and Dimensions
- ✅ **Slowly Changing Dimensions** (SCD Type 2)
- ✅ **dbt Transformation Layer** (staging → intermediate → marts)
- ✅ **BigQuery Optimization** (partitioning, clustering)
- ✅ **Data Quality Testing**
- ✅ **Performance Tuning**
- ✅ **Production-Ready Code**

### Key Features

- 🏢 **Real-world business scenario**: E-commerce platform with customers, products, orders, and inventory
- 📊 **Complete dimensional model**: 4 dimensions + 2 fact tables
- 🔄 **Incremental loading**: Efficient updates with change data capture
- 📈 **Scalable architecture**: Handles millions of transactions
- 🧪 **Comprehensive testing**: Data quality checks at every layer
- 📖 **Full documentation**: Architecture, setup, and optimization guides

---

## Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Data Architecture                            │
└─────────────────────────────────────────────────────────────────────┘

┌──────────────────┐         ┌──────────────────┐         ┌─────────────────┐
│                  │         │                  │         │                 │
│   PostgreSQL     │────────▶│   dbt Core       │────────▶│   BigQuery      │
│   (OLTP Source)  │  Extract│  (Transform)     │  Load   │  (Data Warehouse)│
│                  │         │                  │         │                 │
└──────────────────┘         └──────────────────┘         └─────────────────┘
       │                              │                             │
       │ Normalized                   │ Staged                      │ Dimensional
       │ 3NF Schema                   │ Transformed                 │ Star Schema
       │                              │ Business Logic              │ Analytics-Ready
       │                              │                             │
       ▼                              ▼                             ▼
  ┌─────────┐                  ┌──────────┐                  ┌──────────┐
  │customers│                  │staging   │                  │dim_date  │
  │products │                  │inter-    │                  │dim_      │
  │orders   │                  │mediate   │                  │customer  │
  │order_   │                  │          │                  │dim_      │
  │items    │                  │          │                  │product   │
  │payments │                  │          │                  │dim_      │
  │reviews  │                  │          │                  │location  │
  │inventory│                  │          │                  │          │
  └─────────┘                  └──────────┘                  │fact_sales│
                                                             │fact_     │
                                                             │inventory │
                                                             └──────────┘
```

### Data Flow

```
1. OLTP Operations (PostgreSQL)
   ├── Customer places order
   ├── Inventory updated
   └── Payment processed

2. ETL Extract (Daily Batch)
   ├── Incremental extraction
   ├── Change data capture
   └── Export to staging

3. dbt Transformation
   ├── Staging: 1:1 source mapping
   ├── Intermediate: Business logic
   └── Marts: Dimensional model

4. BigQuery Load
   ├── Partitioned by date
   ├── Clustered by key columns
   └── Optimized for analytics

5. Analytics & BI
   ├── SQL queries
   ├── Dashboards
   └── Reports
```

### Star Schema Design

```
                    ┌─────────────────┐
                    │   dim_customer  │
                    │   (SCD Type 2)  │
                    └────────┬────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
┌───────▼──────┐      ┌──────▼────────┐   ┌──────▼──────┐
│  dim_date    │      │  fact_sales   │   │ dim_product │
│              │◄─────┤               ├───┤(SCD Type 2) │
└──────────────┘      │  Grain:       │   └─────────────┘
                      │  order_item   │
┌──────────────┐      │               │
│ dim_location │◄─────┤  Measures:    │
└──────────────┘      │  - revenue    │
                      │  - profit     │
                      │  - quantity   │
                      └───────────────┘


                    ┌─────────────────┐
                    │  dim_product    │
                    │  (SCD Type 2)   │
                    └────────┬────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
┌───────▼──────┐      ┌──────▼────────┐
│  dim_date    │      │fact_inventory │
│              │◄─────┤               │
└──────────────┘      │  Grain:       │
                      │  transaction  │
                      │               │
                      │  Measures:    │
                      │  - qty_change │
                      │  - running_   │
                      │    total      │
                      └───────────────┘
```

---

## Business Scenario

### ShopSphere E-Commerce Platform

ShopSphere is an online marketplace selling electronics, clothing, home goods, and more. The platform needs analytics to answer:

**Sales Analytics**
- What are our top-selling products and categories?
- How does revenue trend over time?
- Which customer segments are most valuable?
- What's our average order value and profit margin?

**Customer Analytics**
- How many active customers do we have?
- What's the customer lifetime value?
- How effective are our loyalty programs?
- Which regions generate the most revenue?

**Inventory Analytics**
- Which products are running low on stock?
- What's our inventory turnover rate?
- How many stockouts occurred?
- What's the optimal reorder point?

**Operational Analytics**
- How long does shipping take on average?
- What percentage of orders are cancelled?
- Which payment methods are most popular?
- How do different order sources compare?

---

## Data Model

### Source Schema (PostgreSQL - OLTP)

**Normalized 3NF design optimized for transactional operations**

```
customers (10 columns, PK: customer_id)
├── Basic info: email, name, phone
├── Demographics: date_of_birth, gender
└── Loyalty: customer_segment, loyalty_points

products (15 columns, PK: product_id)
├── Details: product_name, sku, brand
├── Pricing: unit_price, cost_price
└── Category: category_id (FK)

categories (6 columns, PK: category_id)
├── Hierarchy: parent_category_id (self-FK)
└── Classification: category_level

orders (17 columns, PK: order_id)
├── Customer: customer_id (FK)
├── Amounts: total_amount, discount, tax, shipping
├── Tracking: order_status, order_date, shipped_date
└── Address: shipping_address_id (FK)

order_items (7 columns, PK: order_item_id)
├── Order: order_id (FK)
├── Product: product_id (FK)
└── Details: quantity, unit_price, line_total

payments (10 columns, PK: payment_id)
├── Order: order_id (FK)
├── Method: payment_method, payment_gateway
└── Status: payment_status, amount

reviews (11 columns, PK: review_id)
├── Product: product_id (FK)
├── Customer: customer_id (FK)
└── Content: rating, review_text

shipping_addresses (10 columns, PK: address_id)
├── Customer: customer_id (FK)
└── Location: city, state, postal_code, country

inventory_transactions (8 columns, PK: transaction_id)
├── Product: product_id (FK)
├── Type: transaction_type
└── Details: quantity, transaction_date
```

### Target Schema (BigQuery - Data Warehouse)

**Star schema optimized for analytical queries**

#### Dimension Tables

**dim_customer** (SCD Type 2)
- Surrogate Key: `customer_key`
- Natural Key: `customer_id`
- Tracked Attributes: `customer_segment`, `loyalty_points`, `is_active`
- Derived: `age`, `age_group`, `customer_tenure_days`
- Total Columns: 22

**dim_product** (SCD Type 2)
- Surrogate Key: `product_key`
- Natural Key: `product_id`
- Tracked Attributes: `unit_price`, `cost_price`, `is_active`
- Hierarchy: `category_hierarchy`, `parent_category_name`
- Total Columns: 24

**dim_date**
- Surrogate Key: `date_key` (YYYYMMDD format)
- Attributes: All calendar dimensions
- Range: 2020-01-01 to 2030-12-31
- Total Columns: 20

**dim_location**
- Surrogate Key: `location_key`
- Natural Key: `address_id`
- Geography: `city`, `state`, `region`, `time_zone`
- Total Columns: 13

#### Fact Tables

**fact_sales** (Transaction Fact)
- Grain: One row per order line item
- Keys: `customer_key`, `product_key`, `order_date_key`, `location_key`
- Measures: `quantity`, `net_revenue`, `profit_amount`, `profit_margin_pct`
- Degenerate Dims: `order_id`, `order_status`, `order_source`
- Partitioned: By `order_date`
- Clustered: By `customer_key`, `product_key`, `order_status`
- Total Columns: 27

**fact_inventory** (Transaction Snapshot)
- Grain: One row per inventory transaction
- Keys: `product_key`, `transaction_date_key`
- Measures: `quantity_change`, `running_total_quantity`
- Degenerate Dims: `transaction_type`, `warehouse_location`
- Partitioned: By `transaction_date`
- Clustered: By `product_key`, `transaction_type`
- Total Columns: 15

---

## Tech Stack

### Core Technologies

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Source Database** | PostgreSQL 15+ | OLTP transactional database |
| **Target Warehouse** | Google BigQuery | Cloud data warehouse |
| **Transformation** | dbt Core 1.7+ | Data transformation and modeling |
| **Orchestration** | dbt Cloud / Airflow | Job scheduling (optional) |
| **Version Control** | Git / GitHub | Source code management |
| **Documentation** | dbt Docs | Auto-generated data catalog |

### Development Tools

- **SQL IDE**: DBeaver, DataGrip, or pgAdmin
- **dbt IDE**: VS Code with dbt extension
- **BI Tools**: Looker, Tableau, or Metabase (for consumption)
- **Testing**: dbt tests + custom data quality checks

---

## Project Structure

```
ETL + Data Modeling Project/
│
├── README.md                          # This file
├── LICENSE                            # MIT License
│
├── postgres_schema/                   # PostgreSQL OLTP Schema
│   ├── 01_create_tables.sql          # DDL for all tables
│   └── 02_insert_sample_data.sql     # Sample data generation
│
├── warehouse_schema/                  # Data Warehouse Design
│   └── dimensional_model.md          # Star schema documentation
│
├── shopsphere_dbt/                    # dbt Project
│   ├── dbt_project.yml               # dbt configuration
│   ├── profiles.yml.example          # Connection profiles template
│   │
│   ├── models/                        # dbt models
│   │   ├── staging/                  # Staging layer (1:1 with source)
│   │   │   └── postgres/
│   │   │       ├── _postgres__sources.yml
│   │   │       ├── stg_postgres__customers.sql
│   │   │       ├── stg_postgres__products.sql
│   │   │       ├── stg_postgres__orders.sql
│   │   │       ├── stg_postgres__order_items.sql
│   │   │       ├── stg_postgres__categories.sql
│   │   │       ├── stg_postgres__payments.sql
│   │   │       ├── stg_postgres__shipping_addresses.sql
│   │   │       ├── stg_postgres__inventory_transactions.sql
│   │   │       └── stg_postgres__reviews.sql
│   │   │
│   │   ├── intermediate/             # Business logic layer
│   │   │   ├── int_orders_enriched.sql
│   │   │   └── int_product_hierarchy.sql
│   │   │
│   │   └── marts/                    # Dimensional model (star schema)
│   │       ├── core/
│   │       │   ├── dim_date.sql
│   │       │   ├── dim_customer.sql
│   │       │   ├── dim_product.sql
│   │       │   └── dim_location.sql
│   │       ├── sales/
│   │       │   └── fact_sales.sql
│   │       └── inventory/
│   │           └── fact_inventory.sql
│   │
│   ├── macros/                       # Custom dbt macros
│   ├── tests/                        # Custom data quality tests
│   ├── analyses/                     # Ad-hoc analyses
│   └── seeds/                        # CSV reference data
│
├── bigquery_setup/                    # BigQuery Configuration
│   └── BIGQUERY_SETUP.md             # Setup instructions
│
└── docs/                              # Documentation
    └── PERFORMANCE_OPTIMIZATION.md   # Performance tuning guide
```

---

## Quick Start

### Prerequisites

1. **PostgreSQL 15+** installed locally or on cloud
2. **Google Cloud Platform** account with BigQuery enabled
3. **Python 3.8+** installed
4. **dbt-core** and **dbt-bigquery** installed

### 5-Minute Setup

```bash
# 1. Clone the repository
git clone https://github.com/yourusername/shopsphere-data-warehouse.git
cd shopsphere-data-warehouse

# 2. Set up PostgreSQL
psql -U postgres
CREATE DATABASE shopsphere;
\c shopsphere
\i postgres_schema/01_create_tables.sql
\i postgres_schema/02_insert_sample_data.sql
\q

# 3. Install dbt dependencies
pip install dbt-core dbt-bigquery dbt-postgres

# 4. Configure dbt profile
cp shopsphere_dbt/profiles.yml.example ~/.dbt/profiles.yml
# Edit ~/.dbt/profiles.yml with your credentials

# 5. Test dbt connection
cd shopsphere_dbt
dbt debug

# 6. Run dbt models
dbt deps                    # Install packages
dbt run --full-refresh      # Build all models
dbt test                    # Run data quality tests
dbt docs generate           # Generate documentation
dbt docs serve              # View docs at http://localhost:8080

# 7. Query your data warehouse!
# Open BigQuery Console and run:
SELECT
    c.customer_segment,
    COUNT(DISTINCT f.order_id) as orders,
    SUM(f.net_revenue) as revenue
FROM `shopsphere_dev.fact_sales` f
JOIN `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
GROUP BY c.customer_segment;
```

---

## Detailed Setup

### 1. PostgreSQL Setup

#### Install PostgreSQL
```bash
# macOS
brew install postgresql@15

# Ubuntu/Debian
sudo apt-get install postgresql-15

# Windows
# Download from https://www.postgresql.org/download/windows/
```

#### Create Database and Load Schema
```bash
# Start PostgreSQL
pg_ctl -D /usr/local/var/postgres start

# Create database
createdb shopsphere

# Load schema and data
psql -d shopsphere -f postgres_schema/01_create_tables.sql
psql -d shopsphere -f postgres_schema/02_insert_sample_data.sql

# Verify
psql -d shopsphere -c "SELECT COUNT(*) FROM customers;"
```

### 2. BigQuery Setup

See detailed instructions in [`bigquery_setup/BIGQUERY_SETUP.md`](bigquery_setup/BIGQUERY_SETUP.md)

**Summary:**
1. Create GCP project
2. Enable BigQuery API
3. Create service account with BigQuery Admin role
4. Download JSON key file
5. Create datasets (dev, prod, staging)

```bash
export PROJECT_ID="shopsphere-analytics"
gcloud config set project $PROJECT_ID
bq mk --location=US shopsphere_dev
```

### 3. dbt Configuration

#### Install dbt
```bash
pip install dbt-core dbt-bigquery dbt-postgres
```

#### Configure Profile
```bash
# Copy example profile
cp shopsphere_dbt/profiles.yml.example ~/.dbt/profiles.yml

# Edit with your credentials
nano ~/.dbt/profiles.yml
```

Example `~/.dbt/profiles.yml`:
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
      keyfile: /path/to/service-account-key.json
      location: US
```

#### Test Connection
```bash
cd shopsphere_dbt
dbt debug
```

---

## Usage

### Running dbt Models

#### Full Refresh (Initial Load)
```bash
# Build all models from scratch
dbt run --full-refresh

# Build specific model groups
dbt run --select tag:staging --full-refresh
dbt run --select tag:dimension
dbt run --select tag:fact
```

#### Incremental Updates
```bash
# Run all models (incremental where configured)
dbt run

# Run only changed models
dbt run --select state:modified+
```

#### Model Selection
```bash
# Run specific model and downstream dependencies
dbt run --select dim_customer+

# Run specific model and upstream dependencies
dbt run --select +fact_sales

# Run all models in a directory
dbt run --select models/marts/sales

# Run by tag
dbt run --select tag:scd_type_2
```

### Testing

```bash
# Run all tests
dbt test

# Test specific model
dbt test --select dim_customer

# Test sources
dbt test --select source:postgres_shopsphere
```

### Documentation

```bash
# Generate documentation
dbt docs generate

# Serve documentation site
dbt docs serve

# View at http://localhost:8080
```

### Example Queries

#### Top Products by Revenue
```sql
SELECT
  p.product_name,
  p.category_name,
  p.brand,
  SUM(f.net_revenue) as total_revenue,
  SUM(f.quantity) as units_sold,
  AVG(f.profit_margin_pct) as avg_margin
FROM
  `shopsphere_dev.fact_sales` f
JOIN
  `shopsphere_dev.dim_product` p ON f.product_key = p.product_key
WHERE
  p.is_current = TRUE
  AND f.order_date >= '2024-01-01'
GROUP BY
  1, 2, 3
ORDER BY
  total_revenue DESC
LIMIT 10;
```

#### Customer Lifetime Value by Segment
```sql
SELECT
  c.customer_segment,
  COUNT(DISTINCT c.customer_key) as customer_count,
  SUM(f.net_revenue) as total_revenue,
  SUM(f.net_revenue) / COUNT(DISTINCT c.customer_key) as avg_ltv,
  AVG(c.customer_tenure_days) as avg_tenure_days
FROM
  `shopsphere_dev.fact_sales` f
JOIN
  `shopsphere_dev.dim_customer` c ON f.customer_key = c.customer_key
WHERE
  c.is_current = TRUE
GROUP BY
  c.customer_segment
ORDER BY
  avg_ltv DESC;
```

#### Monthly Sales Trend
```sql
SELECT
  d.year,
  d.month_name,
  COUNT(DISTINCT f.order_id) as orders,
  SUM(f.net_revenue) as revenue,
  SUM(f.profit_amount) as profit,
  SUM(f.quantity) as units_sold
FROM
  `shopsphere_dev.fact_sales` f
JOIN
  `shopsphere_dev.dim_date` d ON f.order_date_key = d.date_key
WHERE
  d.year >= 2024
GROUP BY
  1, 2, d.month
ORDER BY
  d.year, d.month;
```

---

## Performance Optimization

See detailed guide in [`docs/PERFORMANCE_OPTIMIZATION.md`](docs/PERFORMANCE_OPTIMIZATION.md)

### PostgreSQL Optimizations
- ✅ Indexes on all foreign keys and frequently queried columns
- ✅ Composite indexes for multi-column queries
- ✅ Regular VACUUM and ANALYZE
- ✅ Partitioning for large tables (orders, inventory)
- ✅ Connection pooling with PgBouncer

### BigQuery Optimizations
- ✅ Table partitioning by date (fact tables)
- ✅ Clustering by high-cardinality columns
- ✅ Denormalization for frequently joined dimensions
- ✅ Materialized views for common aggregations
- ✅ Query optimization (partition pruning, column selection)

### dbt Optimizations
- ✅ Incremental models for large fact tables
- ✅ Ephemeral models for CTEs
- ✅ Parallel execution with multiple threads
- ✅ Model selection for faster development

### Expected Performance
- PostgreSQL query response: < 100ms (simple), < 2s (complex)
- BigQuery scan costs: < $1 per TB
- dbt full run: < 15 minutes
- dbt incremental: < 5 minutes
- Data freshness: < 24 hours

---

## Testing

### dbt Tests

#### Generic Tests
```yaml
# models/marts/core/dim_customer.yml
version: 2

models:
  - name: dim_customer
    columns:
      - name: customer_key
        tests:
          - unique
          - not_null
      - name: customer_segment
        tests:
          - accepted_values:
              values: ['premium', 'standard', 'new']
```

#### Custom Tests
```sql
-- tests/assert_profit_margin_positive.sql
SELECT *
FROM {{ ref('fact_sales') }}
WHERE profit_margin_pct < 0
  AND is_cancelled = FALSE
```

#### Data Quality Checks
```bash
# Run all tests
dbt test

# Run tests with warnings
dbt test --warn-error

# Store test failures
dbt test --store-failures
```

---

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow dbt best practices
- Add tests for new models
- Update documentation
- Optimize for performance
- Use meaningful commit messages

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## Acknowledgments

- **dbt** for the amazing transformation framework
- **Google BigQuery** for the scalable data warehouse
- **PostgreSQL** for the reliable source database
- **Kimball Group** for dimensional modeling methodology

---

## Contact & Support

- **Author**: Your Name
- **GitHub**: [@yourusername](https://github.com/yourusername)
- **LinkedIn**: [Your Profile](https://linkedin.com/in/yourprofile)
- **Email**: your.email@example.com

### Questions?

- Check the [documentation](docs/)
- Review [existing issues](https://github.com/yourusername/shopsphere-data-warehouse/issues)
- Open a [new issue](https://github.com/yourusername/shopsphere-data-warehouse/issues/new)

---

## Project Roadmap

### ✅ Phase 1: Foundation (Completed)
- PostgreSQL OLTP schema
- BigQuery warehouse setup
- dbt staging models
- Core dimensions and facts

### 🚧 Phase 2: Enhancement (In Progress)
- Advanced SCD Type 2 implementation
- Incremental loading strategies
- Performance optimization
- Data quality framework

### 📋 Phase 3: Production (Planned)
- CI/CD pipeline (GitHub Actions)
- Automated testing
- Monitoring and alerting
- Data lineage visualization

### 🔮 Phase 4: Advanced (Future)
- Real-time streaming (Kafka → BigQuery)
- Machine learning features
- Data catalog (DataHub / Amundsen)
- Advanced BI dashboards

---

**⭐ Star this repository if you find it helpful!**

# ShopSphere Data Warehouse - Dimensional Model Design

## Overview
This document describes the star schema design for the ShopSphere e-commerce data warehouse. The warehouse follows Kimball methodology with conformed dimensions and fact tables optimized for analytical queries.

## Star Schema Architecture

```
┌─────────────────┐         ┌──────────────────┐
│  dim_customer   │         │   dim_product    │
│  (SCD Type 2)   │         │   (SCD Type 2)   │
└────────┬────────┘         └────────┬─────────┘
         │                           │
         │     ┌──────────────┐      │
         └────►│  fact_sales  │◄─────┘
               └──────┬───────┘
                      │
         ┌────────────┼────────────┐
         │            │            │
┌────────▼─────┐ ┌───▼──────┐ ┌──▼─────────┐
│  dim_date    │ │dim_location│ │dim_payment │
└──────────────┘ └────────────┘ └────────────┘


┌─────────────────┐         ┌──────────────────┐
│  dim_product    │         │   dim_date       │
│  (SCD Type 2)   │         │                  │
└────────┬────────┘         └────────┬─────────┘
         │                           │
         │   ┌───────────────────┐   │
         └──►│ fact_inventory    │◄──┘
             └───────────────────┘
```

## Fact Tables

### 1. fact_sales
**Grain**: One row per order line item (order_item_id)
**Type**: Transaction fact table
**Update Frequency**: Daily batch load

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| sales_key | INTEGER | Surrogate key | Auto-generated |
| order_item_id | INTEGER | Natural key | order_items.order_item_id |
| order_id | INTEGER | Degenerate dimension | orders.order_id |
| customer_key | INTEGER | FK to dim_customer | Lookup via customer_id |
| product_key | INTEGER | FK to dim_product | Lookup via product_id |
| order_date_key | INTEGER | FK to dim_date | Derived from order_date |
| shipped_date_key | INTEGER | FK to dim_date | Derived from shipped_date |
| delivered_date_key | INTEGER | FK to dim_date | Derived from delivered_date |
| location_key | INTEGER | FK to dim_location | Lookup via address |
| payment_method_key | INTEGER | FK to dim_payment_method | Lookup via payment |
| quantity | INTEGER | Measure | order_items.quantity |
| unit_price | DECIMAL(10,2) | Measure | order_items.unit_price |
| discount_amount | DECIMAL(10,2) | Measure | order_items.discount_amount |
| line_total | DECIMAL(12,2) | Measure | order_items.line_total |
| tax_amount | DECIMAL(10,2) | Measure | Calculated from orders |
| shipping_cost | DECIMAL(8,2) | Measure | Calculated from orders |
| gross_amount | DECIMAL(12,2) | Derived measure | line_total + tax + shipping |
| net_revenue | DECIMAL(12,2) | Derived measure | line_total - discount |
| profit_amount | DECIMAL(12,2) | Derived measure | revenue - cost |
| order_status | VARCHAR(50) | Degenerate dimension | orders.order_status |
| order_source | VARCHAR(50) | Degenerate dimension | orders.order_source |
| is_returned | BOOLEAN | Flag | Derived |
| created_at | TIMESTAMP | Audit | Current timestamp |
| updated_at | TIMESTAMP | Audit | Current timestamp |

**Degenerate Dimensions**: order_id, order_status, order_source

### 2. fact_inventory
**Grain**: One row per inventory transaction
**Type**: Transaction snapshot fact table
**Update Frequency**: Daily batch load

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| inventory_key | INTEGER | Surrogate key | Auto-generated |
| transaction_id | INTEGER | Natural key | inventory_transactions.transaction_id |
| product_key | INTEGER | FK to dim_product | Lookup via product_id |
| transaction_date_key | INTEGER | FK to dim_date | Derived from transaction_date |
| transaction_type | VARCHAR(20) | Degenerate dimension | transaction_type |
| quantity_change | INTEGER | Measure | quantity |
| warehouse_location | VARCHAR(100) | Degenerate dimension | warehouse_location |
| running_total_quantity | INTEGER | Derived measure | Calculated |
| created_at | TIMESTAMP | Audit | Current timestamp |

## Dimension Tables

### 1. dim_customer (SCD Type 2)
**Description**: Customer information with historical tracking
**Surrogate Key**: customer_key
**Natural Key**: customer_id

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| customer_key | INTEGER | Surrogate key | Auto-generated |
| customer_id | INTEGER | Natural key | customers.customer_id |
| email | VARCHAR(255) | Attribute | customers.email |
| first_name | VARCHAR(100) | Attribute | customers.first_name |
| last_name | VARCHAR(100) | Attribute | customers.last_name |
| full_name | VARCHAR(200) | Derived | first_name + last_name |
| phone | VARCHAR(20) | Attribute | customers.phone |
| date_of_birth | DATE | Attribute | customers.date_of_birth |
| age | INTEGER | Derived | Calculated from DOB |
| age_group | VARCHAR(20) | Derived | '18-25', '26-35', etc. |
| gender | VARCHAR(20) | Attribute | customers.gender |
| customer_segment | VARCHAR(50) | Attribute (SCD) | customers.customer_segment |
| loyalty_points | INTEGER | Attribute (SCD) | customers.loyalty_points |
| registration_date | DATE | Attribute | customers.registration_date |
| customer_tenure_days | INTEGER | Derived | Current date - registration |
| is_active | BOOLEAN | Attribute (SCD) | customers.is_active |
| effective_date | DATE | SCD Type 2 | Start of validity |
| end_date | DATE | SCD Type 2 | End of validity |
| is_current | BOOLEAN | SCD Type 2 | Current record flag |
| created_at | TIMESTAMP | Audit | Current timestamp |
| updated_at | TIMESTAMP | Audit | Current timestamp |

**SCD Type 2 Tracked Attributes**: customer_segment, loyalty_points, is_active

### 2. dim_product (SCD Type 2)
**Description**: Product catalog with historical pricing
**Surrogate Key**: product_key
**Natural Key**: product_id

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| product_key | INTEGER | Surrogate key | Auto-generated |
| product_id | INTEGER | Natural key | products.product_id |
| product_name | VARCHAR(255) | Attribute | products.product_name |
| sku | VARCHAR(100) | Attribute | products.sku |
| brand | VARCHAR(100) | Attribute | products.brand |
| category_id | INTEGER | Attribute | products.category_id |
| category_name | VARCHAR(100) | Attribute | categories.category_name |
| parent_category_name | VARCHAR(100) | Attribute | categories (parent) |
| category_hierarchy | VARCHAR(500) | Derived | Full category path |
| unit_price | DECIMAL(10,2) | Attribute (SCD) | products.unit_price |
| cost_price | DECIMAL(10,2) | Attribute (SCD) | products.cost_price |
| profit_margin | DECIMAL(8,2) | Derived | (unit_price - cost) / unit_price |
| weight_kg | DECIMAL(8,2) | Attribute | products.weight_kg |
| is_active | BOOLEAN | Attribute (SCD) | products.is_active |
| launch_date | DATE | Attribute | products.launch_date |
| discontinued_date | DATE | Attribute | products.discontinued_date |
| effective_date | DATE | SCD Type 2 | Start of validity |
| end_date | DATE | SCD Type 2 | End of validity |
| is_current | BOOLEAN | SCD Type 2 | Current record flag |
| created_at | TIMESTAMP | Audit | Current timestamp |
| updated_at | TIMESTAMP | Audit | Current timestamp |

**SCD Type 2 Tracked Attributes**: unit_price, cost_price, is_active

### 3. dim_date
**Description**: Date dimension with calendar attributes
**Surrogate Key**: date_key
**Natural Key**: date_actual

| Column Name | Type | Description |
|------------|------|-------------|
| date_key | INTEGER | Surrogate key (YYYYMMDD format) |
| date_actual | DATE | Actual date |
| day_of_week | INTEGER | 1-7 (Monday-Sunday) |
| day_name | VARCHAR(10) | 'Monday', 'Tuesday', etc. |
| day_of_month | INTEGER | 1-31 |
| day_of_year | INTEGER | 1-366 |
| week_of_year | INTEGER | 1-53 |
| week_start_date | DATE | Monday of the week |
| month | INTEGER | 1-12 |
| month_name | VARCHAR(10) | 'January', 'February', etc. |
| month_abbr | VARCHAR(3) | 'Jan', 'Feb', etc. |
| quarter | INTEGER | 1-4 |
| quarter_name | VARCHAR(10) | 'Q1', 'Q2', etc. |
| year | INTEGER | YYYY |
| year_month | VARCHAR(7) | 'YYYY-MM' |
| year_quarter | VARCHAR(7) | 'YYYY-Q1' |
| is_weekend | BOOLEAN | True for Sat/Sun |
| is_holiday | BOOLEAN | True for holidays |
| holiday_name | VARCHAR(100) | Holiday description |
| fiscal_year | INTEGER | Fiscal year |
| fiscal_quarter | INTEGER | Fiscal quarter |
| fiscal_period | INTEGER | Fiscal period |

### 4. dim_location
**Description**: Shipping location/address dimension
**Surrogate Key**: location_key
**Natural Key**: address_id

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| location_key | INTEGER | Surrogate key | Auto-generated |
| address_id | INTEGER | Natural key | shipping_addresses.address_id |
| address_line1 | VARCHAR(255) | Attribute | shipping_addresses.address_line1 |
| address_line2 | VARCHAR(255) | Attribute | shipping_addresses.address_line2 |
| city | VARCHAR(100) | Attribute | shipping_addresses.city |
| state | VARCHAR(100) | Attribute | shipping_addresses.state |
| state_abbr | VARCHAR(2) | Derived | State abbreviation |
| postal_code | VARCHAR(20) | Attribute | shipping_addresses.postal_code |
| country | VARCHAR(100) | Attribute | shipping_addresses.country |
| region | VARCHAR(50) | Derived | 'Northeast', 'South', etc. |
| time_zone | VARCHAR(50) | Derived | Time zone |
| created_at | TIMESTAMP | Audit | Current timestamp |
| updated_at | TIMESTAMP | Audit | Current timestamp |

### 5. dim_payment_method
**Description**: Payment method and gateway information
**Surrogate Key**: payment_method_key
**Natural Key**: payment_id

| Column Name | Type | Description | Source |
|------------|------|-------------|---------|
| payment_method_key | INTEGER | Surrogate key | Auto-generated |
| payment_method | VARCHAR(50) | Attribute | payments.payment_method |
| payment_gateway | VARCHAR(100) | Attribute | payments.payment_gateway |
| card_type | VARCHAR(50) | Derived | 'Visa', 'Mastercard', etc. |
| is_digital_wallet | BOOLEAN | Derived | True for PayPal, etc. |
| created_at | TIMESTAMP | Audit | Current timestamp |

## Design Principles

### 1. Grain Definition
Each fact table has a clearly defined grain:
- **fact_sales**: One row per order line item
- **fact_inventory**: One row per inventory transaction

### 2. Slowly Changing Dimensions (SCD Type 2)
- **dim_customer**: Tracks changes in customer segment and loyalty tier
- **dim_product**: Tracks price changes and product status changes

SCD Type 2 implementation:
- `effective_date`: When the record becomes valid
- `end_date`: When the record expires (9999-12-31 for current)
- `is_current`: Boolean flag for current record

### 3. Conformed Dimensions
- **dim_date**: Used across all facts
- **dim_product**: Shared between sales and inventory facts

### 4. Surrogate Keys
All dimensions use auto-incrementing integer surrogate keys for:
- Performance optimization
- Insulation from source system changes
- Support for SCD Type 2

### 5. Degenerate Dimensions
Store directly in fact tables when they don't warrant separate dimensions:
- order_id, order_status, order_source in fact_sales
- transaction_type, warehouse_location in fact_inventory

## Query Optimization Strategies

### BigQuery Partitioning
- **fact_sales**: Partition by order_date_key
- **fact_inventory**: Partition by transaction_date_key
- **dim_date**: No partitioning needed (small dimension)

### BigQuery Clustering
- **fact_sales**: Cluster by (customer_key, product_key, order_status)
- **fact_inventory**: Cluster by (product_key, transaction_type)
- **dim_customer**: Cluster by (customer_segment, is_current)
- **dim_product**: Cluster by (category_id, is_current)

### Indexing Strategy (PostgreSQL Source)
Already implemented in OLTP schema for efficient extraction.

## Data Refresh Strategy

### Full Load (Initial)
1. Load all dimensions (respecting SCD logic)
2. Generate dim_date for 10 years (past 5 + future 5)
3. Load all facts with appropriate key lookups

### Incremental Load (Daily)
1. Update/Insert changed dimension records
2. Insert new fact records based on updated_at timestamp
3. Update derived measures if needed

## Metrics & KPIs

### Sales Metrics
- Total Revenue = SUM(net_revenue)
- Total Profit = SUM(profit_amount)
- Average Order Value = SUM(line_total) / COUNT(DISTINCT order_id)
- Conversion Rate = Orders / Unique Visitors
- Customer Lifetime Value = SUM(revenue) per customer

### Product Metrics
- Units Sold = SUM(quantity)
- Revenue by Category = SUM(revenue) GROUP BY category
- Top Products = ORDER BY revenue DESC
- Profit Margin % = (Revenue - Cost) / Revenue

### Customer Metrics
- Customer Acquisition = COUNT(new customers)
- Customer Retention = Repeat customers / Total customers
- Average Customer Tenure = AVG(customer_tenure_days)
- Segment Distribution = COUNT(*) GROUP BY segment

### Inventory Metrics
- Stock Levels = SUM(quantity_change)
- Inventory Turnover = COGS / Average Inventory
- Stock-out Events = COUNT(WHERE stock = 0)

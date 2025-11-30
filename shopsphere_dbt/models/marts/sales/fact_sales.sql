{{
  config(
    materialized='table',
    tags=['fact', 'sales'],
    partition_by={
      "field": "order_date",
      "data_type": "timestamp",
      "granularity": "day"
    },
    cluster_by=['customer_key', 'product_key', 'order_status']
  )
}}

/*
    Sales fact table at order_item grain.
    One row per order line item with all relevant measures and dimension keys.

    Grain: One row per order_item_id
    Fact Type: Transaction
    Update Frequency: Daily incremental
*/

with orders_enriched as (
    select * from {{ ref('int_orders_enriched') }}
),

dim_customer as (
    select
        customer_key,
        customer_id,
        is_current
    from {{ ref('dim_customer') }}
    where is_current = true  -- Only join to current customer records
),

dim_product as (
    select
        product_key,
        product_id,
        is_current
    from {{ ref('dim_product') }}
    where is_current = true  -- Only join to current product records
),

dim_location as (
    select
        location_key,
        address_id
    from {{ ref('dim_location') }}
),

dim_date as (
    select
        date_key,
        date_actual
    from {{ ref('dim_date') }}
),

fact_sales as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['oe.order_item_id']) }} as sales_key,

        -- Natural key
        oe.order_item_id,

        -- Degenerate dimensions
        oe.order_id,
        oe.order_status,
        oe.order_source,
        oe.promo_code,

        -- Foreign keys to dimensions
        coalesce(dc.customer_key, -1) as customer_key,
        coalesce(dp.product_key, -1) as product_key,
        coalesce(dl.location_key, -1) as location_key,
        coalesce(d_order.date_key, -1) as order_date_key,
        coalesce(d_ship.date_key, -1) as shipped_date_key,
        coalesce(d_deliv.date_key, -1) as delivered_date_key,

        -- Date fields (for partitioning and filtering)
        oe.order_date,
        oe.shipped_date,
        oe.delivered_date,

        -- Quantity measures
        oe.quantity,

        -- Amount measures
        oe.unit_price,
        oe.line_discount_amount,
        oe.line_total,
        oe.allocated_tax_amount,
        oe.allocated_shipping_cost,
        oe.line_cost,

        -- Derived measures
        oe.net_revenue,
        oe.gross_amount,
        oe.profit_amount,
        oe.profit_margin_pct,

        -- Additional metrics
        oe.line_total * oe.quantity as total_line_value,

        -- Flags
        oe.is_cancelled,
        oe.is_delivered,
        oe.is_shipped,

        -- Payment information (degenerate)
        oe.payment_method,
        oe.payment_status,

        -- Audit
        oe.created_at as transaction_created_at,
        current_timestamp() as etl_created_at

    from orders_enriched oe

    -- Join to dimensions to get surrogate keys
    left join dim_customer dc
        on oe.customer_id = dc.customer_id

    left join dim_product dp
        on oe.product_id = dp.product_id

    left join dim_location dl
        on oe.shipping_address_id = dl.address_id

    left join dim_date d_order
        on cast(oe.order_date as date) = d_order.date_actual

    left join dim_date d_ship
        on cast(oe.shipped_date as date) = d_ship.date_actual

    left join dim_date d_deliv
        on cast(oe.delivered_date as date) = d_deliv.date_actual
)

select * from fact_sales

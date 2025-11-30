{{
  config(
    materialized='view',
    tags=['intermediate', 'orders']
  )
}}

/*
    This intermediate model enriches order_items with order, product, and customer details.
    Used as foundation for fact_sales.
*/

with orders as (
    select * from {{ ref('stg_postgres__orders') }}
),

order_items as (
    select * from {{ ref('stg_postgres__order_items') }}
),

products as (
    select * from {{ ref('stg_postgres__products') }}
),

customers as (
    select * from {{ ref('stg_postgres__customers') }}
),

payments as (
    select * from {{ ref('stg_postgres__payments') }}
),

enriched as (
    select
        -- Order item identifiers
        oi.order_item_id,
        oi.order_id,

        -- Customer details
        o.customer_id,
        c.email as customer_email,
        c.full_name as customer_name,
        c.customer_segment,

        -- Product details
        oi.product_id,
        p.product_name,
        p.sku,
        p.brand,
        p.category_id,

        -- Dates
        o.order_date,
        o.shipped_date,
        o.delivered_date,
        o.cancelled_date,

        -- Order details
        o.order_status,
        o.order_source,
        o.shipping_address_id,
        o.promo_code,

        -- Line item measures
        oi.quantity,
        oi.unit_price,
        oi.discount_amount as line_discount_amount,
        oi.line_total,

        -- Product cost (for profit calculation)
        p.cost_price,
        oi.quantity * p.cost_price as line_cost,

        -- Order-level amounts (distributed proportionally to line items)
        o.total_amount as order_total_amount,
        o.discount_amount as order_discount_amount,
        o.tax_amount as order_tax_amount,
        o.shipping_cost as order_shipping_cost,

        -- Calculate this line item's proportion of order total
        case
            when o.total_amount > 0
            then oi.line_total / o.total_amount
            else 0
        end as line_proportion,

        -- Distribute order-level amounts to line items
        case
            when o.total_amount > 0
            then (oi.line_total / o.total_amount) * o.tax_amount
            else 0
        end as allocated_tax_amount,

        case
            when o.total_amount > 0
            then (oi.line_total / o.total_amount) * o.shipping_cost
            else 0
        end as allocated_shipping_cost,

        -- Payment details (one payment per order, joined for convenience)
        p_pay.payment_method,
        p_pay.payment_status,
        p_pay.payment_gateway,

        -- Derived flags
        case when o.order_status = 'cancelled' then true else false end as is_cancelled,
        case when o.order_status = 'delivered' then true else false end as is_delivered,
        case when o.shipped_date is not null then true else false end as is_shipped,

        -- Audit
        oi.created_at

    from order_items oi
    inner join orders o on oi.order_id = o.order_id
    inner join products p on oi.product_id = p.product_id
    inner join customers c on o.customer_id = c.customer_id
    left join payments p_pay on o.order_id = p_pay.order_id
        and p_pay.payment_status = 'completed'  -- Only include successful payments
),

final as (
    select
        *,

        -- Calculate derived measures
        line_total - line_discount_amount as net_revenue,
        line_total + allocated_tax_amount + allocated_shipping_cost as gross_amount,
        (line_total - line_discount_amount) - line_cost as profit_amount,

        -- Calculate profit margin
        case
            when line_total > 0
            then ((line_total - line_discount_amount) - line_cost) / line_total
            else 0
        end as profit_margin_pct

    from enriched
)

select * from final

{{
  config(
    materialized='view',
    tags=['staging', 'orders']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'orders') }}
),

renamed as (
    select
        -- Primary key
        order_id,

        -- Foreign keys
        customer_id,
        shipping_address_id,

        -- Order details
        order_status,
        order_source,
        promo_code,

        -- Amounts
        cast(total_amount as numeric(12,2)) as total_amount,
        cast(discount_amount as numeric(10,2)) as discount_amount,
        cast(tax_amount as numeric(10,2)) as tax_amount,
        cast(shipping_cost as numeric(8,2)) as shipping_cost,

        -- Dates
        cast(order_date as timestamp) as order_date,
        cast(shipped_date as timestamp) as shipped_date,
        cast(delivered_date as timestamp) as delivered_date,
        cast(cancelled_date as timestamp) as cancelled_date,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

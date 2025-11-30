{{
  config(
    materialized='view',
    tags=['staging', 'order_items']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'order_items') }}
),

renamed as (
    select
        -- Primary key
        order_item_id,

        -- Foreign keys
        order_id,
        product_id,

        -- Measures
        quantity,
        cast(unit_price as numeric(10,2)) as unit_price,
        cast(discount_amount as numeric(10,2)) as discount_amount,
        cast(line_total as numeric(12,2)) as line_total,

        -- Audit fields
        cast(created_at as timestamp) as created_at

    from source
)

select * from renamed

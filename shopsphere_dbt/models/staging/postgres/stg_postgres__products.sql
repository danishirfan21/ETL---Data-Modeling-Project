{{
  config(
    materialized='view',
    tags=['staging', 'products']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'products') }}
),

renamed as (
    select
        -- Primary key
        product_id,

        -- Product details
        product_name,
        sku,
        brand,
        description,

        -- Categorization
        category_id,

        -- Pricing
        cast(unit_price as numeric(10,2)) as unit_price,
        cast(cost_price as numeric(10,2)) as cost_price,
        cast(weight_kg as numeric(8,2)) as weight_kg,

        -- Status and dates
        is_active,
        cast(launch_date as date) as launch_date,
        cast(discontinued_date as date) as discontinued_date,

        -- Foreign keys
        supplier_id,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

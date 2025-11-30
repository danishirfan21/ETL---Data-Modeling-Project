{{
  config(
    materialized='table',
    tags=['dimension', 'core', 'scd_type_2'],
    unique_key='product_key'
  )
}}

/*
    Product dimension with SCD Type 2 implementation.
    Tracks historical changes in pricing (unit_price, cost_price) and product status.

    SCD Type 2 columns:
    - effective_date: When this record becomes valid
    - end_date: When this record expires (9999-12-31 for current)
    - is_current: Boolean flag for current record
*/

with products as (
    select * from {{ ref('int_product_hierarchy') }}
),

product_dimension as (
    select
        -- Surrogate key (in production, use proper surrogate key generation)
        row_number() over (order by product_id, updated_at) as product_key,

        -- Natural key
        product_id,

        -- Product details
        product_name,
        sku,
        brand,
        description,
        weight_kg,

        -- Category hierarchy
        category_id,
        category_name,
        parent_category_id,
        parent_category_name,
        category_level,
        category_hierarchy,

        -- SCD Type 2 tracked attributes (pricing)
        unit_price,
        cost_price,
        profit_per_unit,
        profit_margin_pct,

        -- Product lifecycle
        is_active,
        launch_date,
        discontinued_date,

        -- Derived product attributes
        case
            when discontinued_date is not null then 'Discontinued'
            when is_active = false then 'Inactive'
            when date_diff(current_date(), launch_date, day) < 30 then 'New Launch'
            when date_diff(current_date(), launch_date, day) < 365 then 'Recent'
            else 'Established'
        end as product_lifecycle_stage,

        -- Price tier classification
        case
            when unit_price < 50 then 'Budget'
            when unit_price between 50 and 200 then 'Mid-range'
            when unit_price between 200 and 1000 then 'Premium'
            else 'Luxury'
        end as price_tier,

        -- SCD Type 2 fields
        cast(updated_at as date) as effective_date,
        cast('{{ var("scd_end_date") }}' as date) as end_date,
        true as is_current,  -- Simplified: all records current in this example

        -- Audit fields
        created_at,
        updated_at

    from products
)

select * from product_dimension

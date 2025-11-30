{{
  config(
    materialized='view',
    tags=['intermediate', 'products']
  )
}}

/*
    This model enriches products with category hierarchy information.
    Handles both parent and child categories.
*/

with products as (
    select * from {{ ref('stg_postgres__products') }}
),

categories as (
    select * from {{ ref('stg_postgres__categories') }}
),

parent_categories as (
    select
        category_id as parent_id,
        category_name as parent_category_name
    from categories
),

product_with_hierarchy as (
    select
        -- Product details
        p.product_id,
        p.product_name,
        p.sku,
        p.brand,
        p.description,
        p.unit_price,
        p.cost_price,
        p.weight_kg,
        p.is_active,
        p.launch_date,
        p.discontinued_date,

        -- Category details
        p.category_id,
        c.category_name,
        c.category_level,
        c.parent_category_id,

        -- Parent category (if exists)
        pc.parent_category_name,

        -- Build category hierarchy path
        case
            when c.category_level = 1 then c.category_name
            when c.category_level = 2 then concat(pc.parent_category_name, ' > ', c.category_name)
            else c.category_name
        end as category_hierarchy,

        -- Derived metrics
        round((p.unit_price - p.cost_price) / nullif(p.unit_price, 0) * 100, 2) as profit_margin_pct,
        p.unit_price - p.cost_price as profit_per_unit,

        -- Audit
        p.created_at,
        p.updated_at

    from products p
    inner join categories c on p.category_id = c.category_id
    left join parent_categories pc on c.parent_category_id = pc.parent_id
)

select * from product_with_hierarchy

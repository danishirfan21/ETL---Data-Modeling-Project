{{
  config(
    materialized='view',
    tags=['staging', 'reviews']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'reviews') }}
),

renamed as (
    select
        -- Primary key
        review_id,

        -- Foreign keys
        product_id,
        customer_id,
        order_id,

        -- Review details
        rating,
        review_title,
        review_text,
        is_verified_purchase,
        helpful_count,

        -- Dates
        cast(review_date as timestamp) as review_date,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

{{
  config(
    materialized='view',
    tags=['staging', 'categories']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'categories') }}
),

renamed as (
    select
        -- Primary key
        category_id,

        -- Category details
        category_name,
        parent_category_id,
        category_level,
        description,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

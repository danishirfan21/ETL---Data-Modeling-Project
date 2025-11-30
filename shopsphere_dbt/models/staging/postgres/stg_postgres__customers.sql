{{
  config(
    materialized='view',
    tags=['staging', 'customers']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'customers') }}
),

renamed as (
    select
        -- Primary key
        customer_id,

        -- Customer details
        email,
        first_name,
        last_name,
        concat(first_name, ' ', last_name) as full_name,
        phone,
        date_of_birth,
        gender,

        -- Segmentation
        customer_segment,
        loyalty_points,

        -- Status flags
        is_active,

        -- Dates
        cast(registration_date as timestamp) as registration_date,
        cast(last_login_date as timestamp) as last_login_date,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

{{
  config(
    materialized='view',
    tags=['staging', 'addresses']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'shipping_addresses') }}
),

renamed as (
    select
        -- Primary key
        address_id,

        -- Foreign keys
        customer_id,

        -- Address details
        address_line1,
        address_line2,
        city,
        state,
        postal_code,
        country,

        -- Flags
        is_default,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

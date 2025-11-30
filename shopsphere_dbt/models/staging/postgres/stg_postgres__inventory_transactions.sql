{{
  config(
    materialized='view',
    tags=['staging', 'inventory']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'inventory_transactions') }}
),

renamed as (
    select
        -- Primary key
        transaction_id,

        -- Foreign keys
        product_id,

        -- Transaction details
        transaction_type,
        quantity,
        warehouse_location,
        notes,

        -- Dates
        cast(transaction_date as timestamp) as transaction_date,

        -- Audit fields
        cast(created_at as timestamp) as created_at

    from source
)

select * from renamed

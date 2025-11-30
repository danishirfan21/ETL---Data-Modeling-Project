{{
  config(
    materialized='view',
    tags=['staging', 'payments']
  )
}}

with source as (
    select * from {{ source('postgres_shopsphere', 'payments') }}
),

renamed as (
    select
        -- Primary key
        payment_id,

        -- Foreign keys
        order_id,

        -- Payment details
        payment_method,
        payment_status,
        payment_gateway,
        transaction_id,
        card_last_four,

        -- Amounts
        cast(amount as numeric(12,2)) as amount,

        -- Dates
        cast(payment_date as timestamp) as payment_date,

        -- Audit fields
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at

    from source
)

select * from renamed

{{
  config(
    materialized='table',
    tags=['dimension', 'core', 'scd_type_2'],
    unique_key='customer_key'
  )
}}

/*
    Customer dimension with SCD Type 2 implementation.
    Tracks historical changes in customer_segment and loyalty_points.

    SCD Type 2 columns:
    - effective_date: When this record becomes valid
    - end_date: When this record expires (9999-12-31 for current)
    - is_current: Boolean flag for current record
*/

with customers as (
    select * from {{ ref('stg_postgres__customers') }}
),

customer_dimension as (
    select
        -- Surrogate key (in production, use a proper surrogate key generation strategy)
        row_number() over (order by customer_id, updated_at) as customer_key,

        -- Natural key
        customer_id,

        -- Customer details
        email,
        first_name,
        last_name,
        full_name,
        phone,
        date_of_birth,
        gender,

        -- Derived demographics
        date_diff(current_date(), date_of_birth, year) as age,
        case
            when date_diff(current_date(), date_of_birth, year) < 18 then 'Under 18'
            when date_diff(current_date(), date_of_birth, year) between 18 and 25 then '18-25'
            when date_diff(current_date(), date_of_birth, year) between 26 and 35 then '26-35'
            when date_diff(current_date(), date_of_birth, year) between 36 and 45 then '36-45'
            when date_diff(current_date(), date_of_birth, year) between 46 and 55 then '46-55'
            when date_diff(current_date(), date_of_birth, year) between 56 and 65 then '56-65'
            else '65+'
        end as age_group,

        -- SCD Type 2 tracked attributes
        customer_segment,
        loyalty_points,
        is_active,

        -- Customer lifecycle
        registration_date,
        date_diff(current_date(), cast(registration_date as date), day) as customer_tenure_days,
        case
            when date_diff(current_date(), cast(registration_date as date), day) < 30 then 'New'
            when date_diff(current_date(), cast(registration_date as date), day) < 365 then 'Active'
            when date_diff(current_date(), cast(registration_date as date), day) < 730 then 'Established'
            else 'Loyal'
        end as customer_lifecycle_stage,

        -- SCD Type 2 fields
        cast(updated_at as date) as effective_date,
        cast('{{ var("scd_end_date") }}' as date) as end_date,  -- Far future date for current records
        true as is_current,  -- Simplified: all records are current in this example

        -- Audit fields
        created_at,
        updated_at

    from customers
)

select * from customer_dimension

{{
  config(
    materialized='table',
    tags=['dimension', 'core'],
    unique_key='location_key'
  )
}}

/*
    Location dimension based on shipping addresses.
    Includes geographic hierarchy and regional classification.
*/

with addresses as (
    select * from {{ ref('stg_postgres__shipping_addresses') }}
),

location_dimension as (
    select
        -- Surrogate key
        row_number() over (order by address_id) as location_key,

        -- Natural key
        address_id,

        -- Address details
        address_line1,
        address_line2,
        city,
        state,
        postal_code,
        country,

        -- Derived geographic attributes
        -- State abbreviation mapping (simplified for common states)
        case
            when state = 'New York' then 'NY'
            when state = 'California' then 'CA'
            when state = 'Texas' then 'TX'
            when state = 'Florida' then 'FL'
            when state = 'Illinois' then 'IL'
            when state = 'Pennsylvania' then 'PA'
            when state = 'Arizona' then 'AZ'
            else upper(substr(state, 1, 2))
        end as state_abbr,

        -- Regional classification (US Census regions)
        case
            when state in ('Connecticut', 'Maine', 'Massachusetts', 'New Hampshire',
                          'Rhode Island', 'Vermont', 'New Jersey', 'New York', 'Pennsylvania')
                then 'Northeast'
            when state in ('Indiana', 'Illinois', 'Michigan', 'Ohio', 'Wisconsin',
                          'Iowa', 'Kansas', 'Minnesota', 'Missouri', 'Nebraska',
                          'North Dakota', 'South Dakota')
                then 'Midwest'
            when state in ('Delaware', 'Florida', 'Georgia', 'Maryland', 'North Carolina',
                          'South Carolina', 'Virginia', 'West Virginia', 'Alabama',
                          'Kentucky', 'Mississippi', 'Tennessee', 'Arkansas', 'Louisiana',
                          'Oklahoma', 'Texas')
                then 'South'
            when state in ('Arizona', 'Colorado', 'Idaho', 'Montana', 'Nevada',
                          'New Mexico', 'Utah', 'Wyoming', 'Alaska', 'California',
                          'Hawaii', 'Oregon', 'Washington')
                then 'West'
            else 'Other'
        end as region,

        -- Time zone (simplified)
        case
            when state in ('Maine', 'New York', 'Pennsylvania', 'Florida', 'Georgia')
                then 'Eastern'
            when state in ('Texas', 'Illinois', 'Wisconsin', 'Tennessee')
                then 'Central'
            when state in ('Colorado', 'Arizona', 'Utah', 'Montana')
                then 'Mountain'
            when state in ('California', 'Washington', 'Oregon', 'Nevada')
                then 'Pacific'
            else 'Unknown'
        end as time_zone,

        -- Audit fields
        created_at,
        updated_at

    from addresses
)

select * from location_dimension

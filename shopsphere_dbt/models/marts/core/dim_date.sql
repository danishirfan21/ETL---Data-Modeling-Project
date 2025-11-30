{{
  config(
    materialized='table',
    tags=['dimension', 'core'],
    unique_key='date_key'
  )
}}

/*
    Date dimension table spanning multiple years.
    Includes calendar attributes, fiscal periods, and holiday flags.
    Generated programmatically using dbt's date_spine macro.
*/

{{ config(
    post_hook=[
        "CREATE INDEX IF NOT EXISTS idx_dim_date_actual ON {{ this }} (date_actual)",
        "CREATE INDEX IF NOT EXISTS idx_dim_date_year_month ON {{ this }} (year, month)"
    ]
) }}

with date_spine as (
    {{
        dbt_utils.date_spine(
            datepart="day",
            start_date="cast('2020-01-01' as date)",
            end_date="cast('2030-12-31' as date)"
        )
    }}
),

date_dimension as (
    select
        -- Surrogate key in YYYYMMDD format
        cast(format_date('%Y%m%d', date_day) as int64) as date_key,

        -- Actual date
        date_day as date_actual,

        -- Day attributes
        extract(dayofweek from date_day) as day_of_week,  -- 1=Sunday, 7=Saturday
        format_date('%A', date_day) as day_name,
        extract(day from date_day) as day_of_month,
        extract(dayofyear from date_day) as day_of_year,

        -- Week attributes
        extract(week from date_day) as week_of_year,
        date_trunc(date_day, week) as week_start_date,

        -- Month attributes
        extract(month from date_day) as month,
        format_date('%B', date_day) as month_name,
        format_date('%b', date_day) as month_abbr,
        format_date('%Y-%m', date_day) as year_month,

        -- Quarter attributes
        extract(quarter from date_day) as quarter,
        concat('Q', cast(extract(quarter from date_day) as string)) as quarter_name,
        concat(
            cast(extract(year from date_day) as string),
            '-Q',
            cast(extract(quarter from date_day) as string)
        ) as year_quarter,

        -- Year attributes
        extract(year from date_day) as year,

        -- Fiscal year (assuming fiscal year = calendar year, adjust as needed)
        extract(year from date_day) as fiscal_year,
        extract(quarter from date_day) as fiscal_quarter,
        extract(month from date_day) as fiscal_period,

        -- Flags
        case
            when extract(dayofweek from date_day) in (1, 7) then true
            else false
        end as is_weekend,

        -- Holiday flag (simplified - add your specific holidays)
        case
            when extract(month from date_day) = 1 and extract(day from date_day) = 1
                then true  -- New Year's Day
            when extract(month from date_day) = 7 and extract(day from date_day) = 4
                then true  -- Independence Day (US)
            when extract(month from date_day) = 12 and extract(day from date_day) = 25
                then true  -- Christmas
            when extract(month from date_day) = 11
                and extract(dayofweek from date_day) = 5  -- Thursday
                and extract(day from date_day) between 22 and 28
                then true  -- Thanksgiving (4th Thursday of November)
            else false
        end as is_holiday,

        -- Holiday name
        case
            when extract(month from date_day) = 1 and extract(day from date_day) = 1
                then 'New Year\'s Day'
            when extract(month from date_day) = 7 and extract(day from date_day) = 4
                then 'Independence Day'
            when extract(month from date_day) = 12 and extract(day from date_day) = 25
                then 'Christmas Day'
            when extract(month from date_day) = 11
                and extract(dayofweek from date_day) = 5
                and extract(day from date_day) between 22 and 28
                then 'Thanksgiving'
            else null
        end as holiday_name,

        -- Current timestamp
        current_timestamp() as created_at

    from date_spine
)

select * from date_dimension

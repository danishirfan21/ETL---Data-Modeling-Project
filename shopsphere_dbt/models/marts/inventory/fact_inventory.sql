{{
  config(
    materialized='table',
    tags=['fact', 'inventory'],
    partition_by={
      "field": "transaction_date",
      "data_type": "timestamp",
      "granularity": "day"
    },
    cluster_by=['product_key', 'transaction_type']
  )
}}

/*
    Inventory fact table at transaction grain.
    One row per inventory transaction with running totals.

    Grain: One row per transaction_id
    Fact Type: Transaction snapshot
    Update Frequency: Daily incremental
*/

with inventory_transactions as (
    select * from {{ ref('stg_postgres__inventory_transactions') }}
),

dim_product as (
    select
        product_key,
        product_id,
        is_current
    from {{ ref('dim_product') }}
    where is_current = true
),

dim_date as (
    select
        date_key,
        date_actual
    from {{ ref('dim_date') }}
),

inventory_with_running_total as (
    select
        it.*,
        -- Calculate running total of inventory for each product
        sum(it.quantity) over (
            partition by it.product_id
            order by it.transaction_date
            rows between unbounded preceding and current row
        ) as running_total_quantity

    from inventory_transactions it
),

fact_inventory as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['it.transaction_id']) }} as inventory_key,

        -- Natural key
        it.transaction_id,

        -- Foreign keys to dimensions
        coalesce(dp.product_key, -1) as product_key,
        coalesce(dd.date_key, -1) as transaction_date_key,

        -- Degenerate dimensions
        it.transaction_type,
        it.warehouse_location,

        -- Date field (for partitioning)
        it.transaction_date,

        -- Measures
        it.quantity as quantity_change,
        it.running_total_quantity,

        -- Derived measures
        abs(it.quantity) as absolute_quantity,
        case
            when it.quantity > 0 then it.quantity
            else 0
        end as quantity_in,
        case
            when it.quantity < 0 then abs(it.quantity)
            else 0
        end as quantity_out,

        -- Inventory value (would need product cost from dim_product)
        -- This would be calculated in a more advanced model

        -- Flags
        case when it.quantity > 0 then true else false end as is_inbound,
        case when it.quantity < 0 then true else false end as is_outbound,
        case when it.running_total_quantity = 0 then true else false end as is_stockout,

        -- Notes
        it.notes,

        -- Audit
        it.created_at as transaction_created_at,
        current_timestamp() as etl_created_at

    from inventory_with_running_total it

    -- Join to dimensions
    left join dim_product dp
        on it.product_id = dp.product_id

    left join dim_date dd
        on cast(it.transaction_date as date) = dd.date_actual
)

select * from fact_inventory

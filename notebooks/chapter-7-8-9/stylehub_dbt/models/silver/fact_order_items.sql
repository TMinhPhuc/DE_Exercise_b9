{{ config(
    materialized = 'incremental',
    incremental_strategy = 'merge',
    unique_key = 'order_item_key'
) }}

with keyed as (
    select
        *,
        {{ dbt_utils.generate_surrogate_key(['id', 'created_at', 'updated_at']) }} as order_item_key,
    from {{ source("stylehub_bronze", "order_items") }}
    {% if is_incremental() %}
    where _airbyte_extracted_at > (select max(ingested_at) from {{ this }})
    {% endif %}
),
ranked as (
    select
        *,
        {{ latest_rank('order_item_key') }} as rn
    from keyed
),
latest as (
    select * from ranked where rn = 1
)
select
    i.order_item_key,
    i.id as order_item_id,
    i.order_id,
    i.product_id,
    i.quantity,
    i.sale_price,
    i.amount,
    i.quantity * p.cost as total_cost,
    o.user_id,
    o.order_status,
    o.order_date,
    i.created_at,
    i.updated_at,
    i._airbyte_extracted_at as ingested_at
from latest as i
join {{ ref('fact_orders') }} as o
on i.order_id = o.order_id
left join {{ ref('dim_products') }} as p
on i.product_id = p.product_id
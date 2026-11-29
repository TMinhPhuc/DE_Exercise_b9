{{ config(
    materialized = 'incremental',
    unique_key = 'shipment_key'
) }}

with keyed as (
    select
        s.*,
        {{ dbt_utils.generate_surrogate_key(['id', 'created_at', 'updated_at']) }} as shipment_key
    from {{ source("stylehub_bronze", "shipments") }} AS s
    {% if is_incremental() %}
        where s.updated_at > ( select max(updated_at) from {{ this }} )
    {% endif %}
),
ranked as (
    select
        *,
        {{ latest_rank() }} as rn
    from keyed
)
select
    id as shipment_id,
    order_id,
    shipped_at,
    delivered_at,
    returned_at,
    updated_at
from ranked
where rn = 1
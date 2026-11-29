{{ config(
    materialized = "ephemeral"
) }}

with ranked as(
    select
        *,
        {{ latest_rank() }} as rn
    from {{ source("stylehub_bronze", "products") }}
)
select
    id,
    name,
    category,
    brand,
    sku,
    department,
    cost,
    retail_price,
    updated_at
from ranked
where rn = 1
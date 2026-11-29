{{ config(
    materialized = "ephemeral"
) }}

with ranked as(
    select
        *,
        {{ latest_rank() }} as rn
    from {{ source("stylehub_bronze", "users") }}
)
select
    id,
    first_name,
    last_name,
    gender,
    age,
    street_address,
    city,
    state,
    country,
    traffic_source,
    latitude,
    longitude,
    email,
    postal_code,
    created_at,
    updated_at
from ranked
where rn = 1
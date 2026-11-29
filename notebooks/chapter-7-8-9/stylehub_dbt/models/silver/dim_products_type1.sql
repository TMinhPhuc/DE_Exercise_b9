select
    id,
    name,
    category,
    brand,
    sku,
    department,
    cost,
    retail_price
from {{ ref('products_snapshot') }}
where valid_to is null
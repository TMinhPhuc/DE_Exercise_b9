with ranked as (
    select
        *,
        row_number() over(
            partition by order_id
            order by updated_at desc, ingested_at desc
        ) as rn
    from {{ ref('fact_orders') }}
),
ranked as (
    select * from ranked where rn = 1
)
select
    order_date,
    count(*) as order_count,
    sum(toral_amount) as revenue
from ranked
where order_status not in ('Returned', 'Cancelled')
group by order_date
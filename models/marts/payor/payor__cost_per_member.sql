WITH members AS (

    SELECT
        payer_source_value AS payer_id
        , max(plan_source_value) AS payer_name
        , count(DISTINCT person_id) AS member_count
        , count(*) AS plan_period_count
    FROM {{ ref('payer_plan_period') }}
    GROUP BY payer_source_value

)

, costs AS (

    SELECT
        payer_id
        , count(*) AS cost_event_count
        , sum(total_cost) AS total_claim_cost
        , sum(paid_by_payer) AS total_paid_by_payer
    FROM {{ ref('int_payor__cost_events') }}
    WHERE payer_id IS NOT NULL
    GROUP BY payer_id

)

SELECT
    m.payer_id
    , m.payer_name
    , m.member_count
    , m.plan_period_count
    , coalesce(c.cost_event_count, 0) AS cost_event_count
    , coalesce(c.total_claim_cost, 0) AS total_claim_cost
    , coalesce(c.total_paid_by_payer, 0) AS total_paid_by_payer
    , coalesce(c.total_claim_cost, 0) / nullif(m.member_count, 0) AS cost_per_member
    , coalesce(c.total_paid_by_payer, 0)
    / nullif(m.member_count, 0) AS paid_by_payer_per_member
FROM members AS m
LEFT JOIN costs AS c
    ON m.payer_id = c.payer_id

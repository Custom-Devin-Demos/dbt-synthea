WITH cost_events AS (

    SELECT
        c.cost_id
        , c.cost_event_id
        , c.cost_domain_id
        , c.total_cost
        , c.paid_by_payer
        , coalesce(vd.person_id, de.person_id, po.person_id) AS person_id
        , coalesce(
            vd.visit_detail_start_date
            , de.drug_exposure_start_date
            , po.procedure_date
        ) AS event_date
    FROM {{ ref('cost') }} AS c
    LEFT JOIN {{ ref('visit_detail') }} AS vd
        ON
            c.cost_domain_id = 'Visit'
            AND c.cost_event_id = vd.visit_detail_id
    LEFT JOIN {{ ref('drug_exposure') }} AS de
        ON
            c.cost_domain_id = 'Drug'
            AND c.cost_event_id = de.drug_exposure_id
    LEFT JOIN {{ ref('procedure_occurrence') }} AS po
        ON
            c.cost_domain_id = 'Procedure'
            AND c.cost_event_id = po.procedure_occurrence_id

)

, payer_attributed AS (

    SELECT
        ce.cost_id
        , ce.cost_event_id
        , ce.cost_domain_id
        , ce.total_cost
        , ce.paid_by_payer
        , ce.person_id
        , ce.event_date
        , ppp.payer_source_value AS payer_id
        , ppp.plan_source_value AS payer_name
        , row_number() OVER (
            PARTITION BY ce.cost_id
            ORDER BY ppp.payer_plan_period_start_date DESC, ppp.payer_plan_period_id ASC
        ) AS payer_plan_rank
    FROM cost_events AS ce
    LEFT JOIN {{ ref('payer_plan_period') }} AS ppp
        ON
            ce.person_id = ppp.person_id
            AND ce.event_date >= ppp.payer_plan_period_start_date
            AND ce.event_date <= ppp.payer_plan_period_end_date

)

SELECT
    cost_id
    , cost_event_id
    , cost_domain_id
    , total_cost
    , paid_by_payer
    , person_id
    , event_date
    , payer_id
    , payer_name
FROM payer_attributed
WHERE payer_plan_rank = 1

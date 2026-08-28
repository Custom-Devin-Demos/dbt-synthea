WITH providers AS (
    SELECT
        provider_id
        , provider_name
        , specialty_source_value
        , gender_source_value
    FROM {{ ref('provider') }}
)

, encounters AS (
    SELECT
        provider_id
        , person_id
        , visit_detail_id
        , visit_detail_start_date
    FROM {{ ref('visit_detail') }}
    WHERE provider_id IS NOT NULL
)

, provider_activity AS (
    SELECT
        provider_id
        , count(visit_detail_id) AS encounter_count
        , count(DISTINCT person_id) AS distinct_patient_count
        , min(visit_detail_start_date) AS first_encounter_date
        , max(visit_detail_start_date) AS last_encounter_date
    FROM encounters
    GROUP BY provider_id
)

, provider_utilization AS (
    SELECT
        p.provider_id
        , p.provider_name
        , p.specialty_source_value
        , p.gender_source_value
        , coalesce(pa.encounter_count, 0) AS encounter_count
        , coalesce(pa.distinct_patient_count, 0) AS distinct_patient_count
        , pa.first_encounter_date
        , pa.last_encounter_date
    FROM providers AS p
    LEFT JOIN provider_activity AS pa
        ON p.provider_id = pa.provider_id
)

SELECT
    provider_id
    , provider_name
    , specialty_source_value
    , gender_source_value
    , encounter_count
    , distinct_patient_count
    , first_encounter_date
    , last_encounter_date
    , rank() OVER (
        PARTITION BY specialty_source_value
        ORDER BY encounter_count DESC
    ) AS specialty_encounter_rank
    , round(
        encounter_count
        / nullif(sum(encounter_count) OVER (PARTITION BY specialty_source_value), 0)
        , 4
    ) AS specialty_encounter_share
FROM provider_utilization

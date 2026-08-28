WITH conditions AS (

    SELECT
        person_id
        , count(*) AS total_conditions
        , count(
            DISTINCT CASE
                WHEN condition_end_date IS NULL THEN condition_concept_id
            END
        ) AS distinct_chronic_conditions
    FROM {{ ref('condition_occurrence') }}
    GROUP BY person_id

)

, encounters AS (

    SELECT
        person_id
        , count(*) AS total_encounters
        , min(visit_start_date) AS first_encounter_date
        , max(visit_start_date) AS last_encounter_date
    FROM {{ ref('visit_occurrence') }}
    GROUP BY person_id

)

, patients AS (

    SELECT
        person_id
        , year_of_birth
        , date_part('year', current_date) - year_of_birth AS current_age
    FROM {{ ref('person') }}

)

SELECT
    p.person_id AS patient_id
    , coalesce(c.total_conditions, 0) AS total_conditions
    , coalesce(c.distinct_chronic_conditions, 0) AS distinct_chronic_conditions
    , e.first_encounter_date
    , e.last_encounter_date
    , coalesce(e.total_encounters, 0) AS total_encounters
    , CASE
        WHEN p.current_age < 18 THEN '0-17'
        WHEN p.current_age < 35 THEN '18-34'
        WHEN p.current_age < 50 THEN '35-49'
        WHEN p.current_age < 65 THEN '50-64'
        ELSE '65+'
    END AS age_band
FROM patients AS p
LEFT JOIN conditions AS c
    ON p.person_id = c.person_id
LEFT JOIN encounters AS e
    ON p.person_id = e.person_id

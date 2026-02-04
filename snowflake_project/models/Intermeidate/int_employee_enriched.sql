-- Intermediate model: Enrich employee data with person information
-- Purpose: Combine employee and person tables, calculate derived fields

WITH employee AS (
    SELECT * FROM {{ ref('stg_employee') }}
),

person AS (
    SELECT * FROM {{ ref('stg_person') }}
),

enriched AS (
    SELECT
        e.employee_id,
        p.first_name,
        p.last_name,
        CONCAT(p.first_name, ' ', p.last_name) AS full_name,
        e.gender,
        e.marital_status,
        e.birth_date,
        FLOOR(DATEDIFF(DAY, e.birth_date, CURRENT_DATE()) / 365.25) AS age,
        e.hire_date,
        DATEDIFF(DAY, e.hire_date, CURRENT_DATE()) / 365.25 AS tenure_years,
        e.job_title,
        e.salaried_flag,
        -- Mask national ID (show only last 4 digits)
        CONCAT('***-**-', RIGHT(e.national_id_number, 4)) AS national_id_masked,
        e.login_id,
        e.organization_node,
        e.organization_level,
        e.vacation_hours,
        e.sick_leave_hours,
        e.vacation_hours + e.sick_leave_hours AS total_leave_hours,
        e.current_flag,
        e.modified_date,
        CURRENT_TIMESTAMP() AS ingestion_timestamp
    FROM employee e
    INNER JOIN person p ON e.employee_id = p.business_entity_id
)

SELECT * FROM enriched

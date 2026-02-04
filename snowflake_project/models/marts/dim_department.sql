-- Dimension model: Department Dimension
-- This model creates the final department dimension for analytics

WITH department AS (
    SELECT * FROM {{ ref('stg_department') }}
),

-- Generate surrogate key
department_dimension AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY department_id) AS department_key,
        -- Business keys
        department_id,
        department_name,
        group_name,
        -- Categorization
        department_type,
        business_unit,
        department_name_normalized,
        -- Audit fields
        modified_date,
        CURRENT_TIMESTAMP() AS created_date,
        CURRENT_TIMESTAMP() AS updated_date
    FROM department
)

SELECT * FROM department_dimension
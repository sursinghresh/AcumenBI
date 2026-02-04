-- Dimension model: Job Position Dimension
-- This model creates the final job position dimension for analytics
-- Extracted from unique job titles in employee data

WITH employee_current AS (
    SELECT * FROM {{ ref('int_employee_current') }}
),

-- Get unique job positions
unique_positions AS (
    SELECT DISTINCT
        job_title,
        department_type,
        business_unit,
        MIN(hire_date) AS first_hire_date,
        MAX(hire_date) AS last_hire_date,
        COUNT(DISTINCT employee_id) AS employee_count
    FROM employee_current
    GROUP BY job_title, department_type, business_unit
),

-- Categorize job levels
job_position_categorized AS (
    SELECT
        job_title,
        department_type,
        business_unit,
        first_hire_date,
        last_hire_date,
        employee_count,
        -- Job level classification
        CASE 
            WHEN job_title LIKE '%Chief%' OR job_title LIKE '%Vice President%' THEN 'Executive'
            WHEN job_title LIKE '%Manager%' OR job_title LIKE '%Director%' THEN 'Management'
            WHEN job_title LIKE '%Senior%' OR job_title LIKE '%Lead%' THEN 'Senior'
            WHEN job_title LIKE '%Specialist%' OR job_title LIKE '%Analyst%' THEN 'Professional'
            WHEN job_title LIKE '%Assistant%' OR job_title LIKE '%Clerk%' THEN 'Support'
            ELSE 'Other'
        END AS job_level,
        -- Job category
        CASE 
            WHEN department_type = 'Manufacturing' THEN 'Operations'
            WHEN department_type = 'Sales' THEN 'Sales'
            WHEN department_type = 'Research & Development' THEN 'Technical'
            WHEN department_type = 'Finance' THEN 'Finance'
            WHEN department_type = 'Executive' THEN 'Management'
            ELSE 'Other'
        END AS job_category,
        -- Normalize job title
        UPPER(TRIM(job_title)) AS job_title_normalized
    FROM unique_positions
),

-- Generate surrogate key
job_position_dimension AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY job_title) AS job_position_key,
        -- Business attributes
        job_title,
        job_level,
        job_category,
        -- Organization context
        department_type,
        business_unit,
        job_title_normalized,
        -- Metrics
        employee_count,
        first_hire_date,
        last_hire_date,
        -- Audit fields
        CURRENT_TIMESTAMP() AS created_date,
        CURRENT_TIMESTAMP() AS updated_date
    FROM job_position_categorized
)

SELECT * FROM job_position_dimension
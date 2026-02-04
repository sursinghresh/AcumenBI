-- Dimension model: Shift Dimension
-- This model creates the final shift dimension for analytics

WITH shift AS (
    SELECT * FROM {{ ref('stg_shift') }}
),

-- Generate surrogate key
shift_dimension AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY shift_id) AS shift_key,
        -- Business keys
        shift_id,
        shift_name,
        shift_type,
        -- Time details
        start_time,
        end_time,
        duration_hours,
        duration_minutes,
        is_overnight_shift,
        shift_name_normalized,
        -- Audit fields
        modified_date,
        CURRENT_TIMESTAMP() AS created_date,
        CURRENT_TIMESTAMP() AS updated_date
    FROM shift
)

SELECT * FROM shift_dimension
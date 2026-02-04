-- Dimension model: Date Dimension
-- This model creates a comprehensive date dimension for time-series analysis
-- Generates dates from 2020-01-01 to 2030-12-31

-- Date range parameters
{% set start_date = '2020-01-01' %}
{% set end_date = '2030-12-31' %}
{% set fiscal_year_start = 7 %} %} -- July

WITH date_series AS (
    -- Generate date series using Snowflake's DATE generation
    SELECT 
        DATEADD(DAY, SEQ4(), DATE('{{ start_date }}')) AS full_date
    FROM TABLE(GENERATOR(ROWCOUNT => 4018)) -- 11 years * 366 days
    WHERE DATEADD(DAY, SEQ4(), DATE('{{ start_date }}')) <= DATE('{{ end_date }'))
),

date_attributes AS (
    SELECT
        full_date,
        -- Basic date components
        YEAR(full_date) AS year,
        QUARTER(full_date) AS quarter,
        MONTH(full_date) AS month,
        DAY(full_date) AS day_of_month,
        DAYOFYEAR(full_date) AS day_of_year,
        DAYOFWEEK(full_date) AS day_of_week,
        WEEKOFYEAR(full_date) AS week_of_year,
        -- Date names
        MONTHNAME(full_date) AS month_name,
        DAYNAME(full_date) AS day_name,
        -- Date formatting
        TO_VARCHAR(full_date, 'YYYY-MM-DD') AS date_iso,
        TO_VARCHAR(full_date, 'YYYYMM') AS year_month,
        TO_VARCHAR(full_date, 'YYYY') AS year_text,
        -- Weekend and holiday indicators
        CASE 
            WHEN DAYOFWEEK(full_date) IN (0, 6) THEN 1
            ELSE 0
        END AS is_weekend,
        CASE 
            WHEN DAYOFWEEK(full_date) IN (0, 6) THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,
        -- Fiscal year calculations (July start)
        CASE 
            WHEN MONTH(full_date) >= {{ fiscal_year_start }} 
            THEN YEAR(full_date) + 1
            ELSE YEAR(full_date)
        END AS fiscal_year,
        CASE 
            WHEN MONTH(full_date) >= {{ fiscal_year_start }} 
            THEN MONTH(full_date) - {{ fiscal_year_start }} + 1
            ELSE MONTH(full_date) + (12 - {{ fiscal_year_start }} + 1)
        END AS fiscal_month,
        CASE 
            WHEN MONTH(full_date) >= {{ fiscal_year_start }} 
            THEN QUARTER(full_date) - 2
            ELSE QUARTER(full_date) + 2
        END AS fiscal_quarter,
        -- Year month quarter format
        TO_VARCHAR(full_date, 'YYYY-"Q"Q') AS year_quarter,
        -- Month and year for grouping
        DATE_TRUNC('MONTH', full_date) AS month_start_date,
        DATE_TRUNC('QUARTER', full_date) AS quarter_start_date,
        DATE_TRUNC('YEAR', full_date) AS year_start_date,
        -- Semester
        CASE 
            WHEN QUARTER(full_date) IN (1, 2) THEN 1
            ELSE 2
        END AS semester,
        -- Week number in month
        CEIL(DAY(full_date) / 7.0) AS week_of_month,
        -- Day classification
        CASE 
            WHEN DAY(full_date) = 1 THEN 'First Day'
            WHEN DAY(full_date) = DATEADD(DAY, -1, DATE_TRUNC('MONTH', DATEADD(MONTH, 1, full_date))) THEN 'Last Day'
            ELSE 'Regular Day'
        END AS day_classification
    FROM date_series
)

SELECT
    -- Surrogate key
    ROW_NUMBER() OVER (ORDER BY full_date) AS date_key,
    -- All date attributes
    full_date,
    year,
    quarter,
    year_quarter,
    month,
    month_name,
    year_month,
    week_of_year,
    week_of_month,
    day_of_month,
    day_of_year,
    day_of_week,
    day_name,
    day_type,
    day_classification,
    semester,
    -- Fiscal attributes
    fiscal_year,
    fiscal_quarter,
    fiscal_month,
    -- Weekend and holiday indicators
    is_weekend,
    -- Date boundaries
    month_start_date,
    quarter_start_date,
    year_start_date,
    -- Date formatting
    date_iso,
    year_text,
    -- Audit fields
    CURRENT_TIMESTAMP() AS created_date
FROM date_attributes
ORDER BY full_date
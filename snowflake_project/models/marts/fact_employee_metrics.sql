-- Fact model: Employee Metrics Fact
-- This model captures employee metrics including leave balances, tenure, and performance indicators
-- Contains snapshot data for historical tracking

WITH employee_current AS (
    SELECT * FROM {{ ref('int_employee_current') }}
),

employee_dim AS (
    SELECT * FROM {{ ref('dim_employee') }}
),

department_dim AS (
    SELECT * FROM {{ ref('dim_department') }}
),

shift_dim AS (
    SELECT * FROM {{ ref('dim_shift') }}
),

job_position_dim AS (
    SELECT * FROM {{ ref('dim_job_position') }}
),

-- Generate monthly snapshots for historical tracking
date_spine AS (
    SELECT full_date
    FROM {{ ref('dim_date') }}
    WHERE full_date >= (SELECT MIN(hire_date) FROM employee_current)
    AND full_date <= CURRENT_DATE()
    AND DAY(full_date) = 1 -- Month start dates
),

-- Cross join employees with dates for snapshots
employee_snapshots AS (
    SELECT 
        ds.full_date AS reporting_date,
        ec.employee_id,
        ec.vacation_hours_balance,
        ec.sick_leave_hours_balance,
        ec.is_active_employee,
        ec.is_current_employee,
        ec.tenure_years,
        ec.department_id,
        ec.shift_id,
        ec.job_title
    FROM date_spine ds
    CROSS JOIN employee_current ec
    WHERE ds.full_date >= ec.hire_date
),

-- Join with dimensions
employee_metrics AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY es.reporting_date, es.employee_id) AS employee_metrics_key,
        -- Foreign keys
        de.employee_key,
        dd.department_key,
        ds.shift_key,
        dp.job_position_key,
        ddate.date_key,
        -- Business keys
        es.employee_id,
        es.department_id,
        es.shift_id,
        es.reporting_date,
        -- Leave metrics
        es.vacation_hours_balance,
        es.sick_leave_hours_balance,
        (es.vacation_hours_balance + es.sick_leave_hours_balance) AS total_leave_balance,
        -- Calculate leave utilization (assuming 80 hours vacation and 40 hours sick per year)
        CASE 
            WHEN es.tenure_years > 0 THEN 
                (80 * es.tenure_years - es.vacation_hours_balance) / (80 * es.tenure_years)
            ELSE 0
        END AS vacation_utilization_rate,
        CASE 
            WHEN es.tenure_years > 0 THEN 
                (40 * es.tenure_years - es.sick_leave_hours_balance) / (40 * es.tenure_years)
            ELSE 0
        END AS sick_utilization_rate,
        -- Tenure metrics
        es.tenure_years,
        FLOOR(es.tenure_years) AS tenure_complete_years,
        ROUND((es.tenure_years - FLOOR(es.tenure_years)) * 12, 0) AS tenure_remaining_months,
        -- Employment status
        es.is_active_employee,
        es.is_current_employee,
        CASE 
            WHEN es.is_active_employee = 1 THEN 'Active'
            WHEN es.is_current_employee = 1 THEN 'Inactive but Current'
            ELSE 'Inactive'
        END AS employment_status,
        -- Time period attributes
        YEAR(es.reporting_date) AS reporting_year,
        MONTH(es.reporting_date) AS reporting_month,
        QUARTER(es.reporting_date) AS reporting_quarter,
        YEAR(es.reporting_date) AS fiscal_year,
        -- Job position details
        dp.job_level,
        dp.job_category,
        -- Department details
        dd.business_unit,
        dd.department_type,
        -- Shift details
        ds.shift_type,
        ds.duration_hours AS shift_duration,
        -- Audit fields
        CURRENT_TIMESTAMP() AS created_date
    FROM employee_snapshots es
    LEFT JOIN employee_dim de ON es.employee_id = de.employee_id
    LEFT JOIN department_dim dd ON es.department_id = dd.department_id
    LEFT JOIN shift_dim ds ON es.shift_id = ds.shift_id
    LEFT JOIN job_position_dim dp ON es.job_title = dp.job_title
    LEFT JOIN {{ ref('dim_date') }} ddate ON es.reporting_date = ddate.full_date
)

SELECT * FROM employee_metrics
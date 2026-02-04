-- Fact model: Employee Leave Fact
-- This model tracks employee leave transactions and patterns
-- Note: This is a placeholder model as AdventureWorks doesn't have detailed leave transaction tables
-- In a real implementation, this would connect to actual leave management system data

WITH employee_current AS (
    SELECT * FROM {{ ref('int_employee_current') }}
),

employee_dim AS (
    SELECT * FROM {{ ref('dim_employee') }}
),

department_dim AS (
    SELECT * FROM {{ ref('dim_department') }}
),

job_position_dim AS (
    SELECT * FROM {{ ref('dim_job_position') }}
),

shift_dim AS (
    SELECT * FROM {{ ref('dim_shift') }}
),

dim_date AS (
    SELECT * FROM {{ ref('dim_date') }}
),

-- Generate synthetic leave data based on leave balances
-- In production, this would be replaced with actual leave transaction data
leave_transactions AS (
    SELECT
        ec.employee_id,
        ec.department_id,
        ec.job_title,
        ec.shift_id,
        -- Simulate leave transactions based on balance
        d.full_date AS leave_date,
        -- Leave types
        CASE 
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 3) = 0 
            THEN 'Vacation'
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 3) = 1 
            THEN 'Sick Leave'
            ELSE 'Personal Leave'
        END AS leave_type,
        -- Leave hours (random distribution)
        CASE 
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 7) = 0 THEN 8.0
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 7) IN (1,2) THEN 4.0
            ELSE 0.0
        END AS leave_hours,
        -- Leave category
        CASE 
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 3) = 0 
            THEN 'Annual Leave'
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 3) = 1 
            THEN 'Health & Safety'
            ELSE 'Other'
        END AS leave_category,
        -- Approval status (assume approved for this simulation)
        'Approved' AS approval_status,
        -- Paid leave indicator
        CASE 
            WHEN MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 3) = 0 
            THEN 1
            ELSE 1
        END AS is_paid_leave
    FROM employee_current ec
    CROSS JOIN dim_date d
    WHERE d.full_date >= ec.hire_date
    AND d.full_date <= CURRENT_DATE()
    AND d.day_of_week NOT IN (0, 6) -- Weekdays only
    AND MOD(ROW_NUMBER() OVER (ORDER BY d.full_date, ec.employee_id), 20) = 0 -- ~5% of working days
),

-- Join with dimensions
employee_leave_fact AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY lt.leave_date, lt.employee_id) AS leave_transaction_key,
        -- Foreign keys
        de.employee_key,
        dd.department_key,
        dp.job_position_key,
        ds.shift_key,
        ddate.date_key,
        -- Business keys
        lt.employee_id,
        lt.department_id,
        lt.leave_date,
        -- Leave details
        lt.leave_type,
        lt.leave_category,
        lt.leave_hours,
        lt.approval_status,
        lt.is_paid_leave,
        -- Period attributes
        YEAR(lt.leave_date) AS leave_year,
        MONTH(lt.leave_date) AS leave_month,
        QUARTER(lt.leave_date) AS leave_quarter,
        WEEKOFYEAR(lt.leave_date) AS leave_week,
        YEAR(lt.leave_date) AS fiscal_year,
        -- Job and department context
        dp.job_level,
        dp.job_category,
        dd.business_unit,
        dd.department_type,
        ds.shift_type,
        -- Employee context at time of leave
        de.tenure_years AS employee_tenure_at_leave,
        de.age AS employee_age_at_leave,
        de.marital_status_normalized,
        de.gender_normalized,
        -- Audit fields
        CURRENT_TIMESTAMP() AS transaction_date,
        CURRENT_TIMESTAMP() AS created_date
    FROM leave_transactions lt
    LEFT JOIN employee_dim de ON lt.employee_id = de.employee_id
    LEFT JOIN department_dim dd ON lt.department_id = dd.department_id
    LEFT JOIN job_position_dim dp ON lt.job_title = dp.job_title
    LEFT JOIN shift_dim ds ON lt.shift_id = ds.shift_id
    LEFT JOIN dim_date ddate ON lt.leave_date = ddate.full_date
    WHERE lt.leave_hours > 0 -- Only include actual leave transactions
)

SELECT * FROM employee_leave_fact
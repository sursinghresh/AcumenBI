-- Intermediate model: Current employee data with department and shift information
-- This model joins employee data with current department and shift assignments
-- models/staging/int_employee_current.sql

WITH employee AS (
    SELECT * FROM {{ ref('stg_employee') }}
),

department AS (
    SELECT * FROM {{ ref('stg_department') }}
),

shift AS (
    SELECT * FROM {{ ref('stg_shift') }}
),

emp_dept_history AS (
    SELECT * FROM {{ ref('stg_employee_department_history') }}
),

-- Get current department assignment for each employee
current_assignment AS (
    SELECT 
        edh.*,
        ROW_NUMBER() OVER (PARTITION BY edh.employee_id ORDER BY edh.start_date DESC) AS rn
    FROM emp_dept_history edh
    WHERE edh.is_current_assignment = 1
),

latest_assignment AS (
    SELECT * FROM current_assignment WHERE rn = 1
),

-- Combine all data
employee_current AS (
    SELECT
        e.employee_id,
        e.employee_number,
        e.login_id,
        e.job_title,
        e.first_name,
        e.middle_name,
        e.last_name,
        e.full_name,
        e.title,
        e.birth_date,
       -- e.age,
        e.hire_date,
        --e.tenure_years,
       e.marital_status,
        -- e.marital_status_normalized,
        e.gender,
       -- e.gender_normalized,
        e.is_salaried,
        e.is_current_employee,
        e.person_type,
        e.vacation_hours_balance,
        e.sick_leave_hours_balance,
        e.modified_date,
        -- Department information
        latest_assignment.department_id,
        d.department_name,
        d.department_type,
        d.group_name,
        d.business_unit,
        -- Shift information
        latest_assignment.shift_id,
        s.shift_name,
        s.shift_type,
        s.duration_hours,
        s.start_time,
        s.end_time,
        s.is_overnight_shift,
        -- Assignment details
        latest_assignment.start_date AS department_start_date,
        latest_assignment.duration_days AS department_tenure_days,
        latest_assignment.duration_months AS department_tenure_months,
        latest_assignment.duration_years AS department_tenure_years,
        -- Additional metrics
        CASE 
            WHEN e.is_current_employee = 1 AND latest_assignment.employee_id IS NOT NULL THEN 1
            ELSE 0
        END AS is_active_employee
    FROM employee e
    LEFT JOIN latest_assignment ON e.employee_id = latest_assignment.employee_id
    LEFT JOIN department d ON latest_assignment.department_id = d.department_id
    LEFT JOIN shift s ON latest_assignment.shift_id = s.shift_id
)

SELECT * FROM employee_current
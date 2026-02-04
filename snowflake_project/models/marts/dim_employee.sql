-- Dimension model: Employee Dimension
-- This model creates the final employee dimension for analytics

WITH employee_current AS (
    SELECT * FROM {{ ref('int_employee_current') }}
),

-- Generate surrogate key
employee_dimension AS (
    SELECT
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY employee_id) AS employee_key,
        -- Business keys
        employee_id,
        employee_number,
        login_id,
        -- Employee attributes
        full_name,
        first_name,
        middle_name,
        last_name,
        title,
        job_title,
        birth_date,
        age,
        hire_date,
        tenure_years,
        marital_status,
        marital_status_normalized,
        gender,
        gender_normalized,
        -- Employment details
        is_salaried,
        is_current_employee,
        is_active_employee,
        person_type,
        -- Leave balances
        vacation_hours_balance,
        sick_leave_hours_balance,
        -- Department information
        department_id,
        department_name,
        department_type,
        group_name,
        business_unit,
        -- Shift information
        shift_id,
        shift_name,
        shift_type,
        duration_hours AS shift_duration_hours,
        -- Assignment details
        department_start_date,
        department_tenure_days,
        department_tenure_months,
        department_tenure_years,
        -- Audit fields
        modified_date,
        CURRENT_TIMESTAMP() AS created_date,
        CURRENT_TIMESTAMP() AS updated_date
    FROM employee_current
)

SELECT * FROM employee_dimension
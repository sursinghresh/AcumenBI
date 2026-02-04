-- Staging model for Employee Department History table
-- This model cleans and standardizes raw department assignment history
-- models/staging/stg_employee_department_history.sql

{{ config(materialized='view') }}

WITH source_emp_dept_history AS (
    SELECT * FROM {{ source('adventureworks_empdepthis', 'EMPLOYEEDEPARTMENTHISTORY') }}
),

renamed AS (
    SELECT
        BusinessEntityID AS employee_id,
        DepartmentID AS department_id,
        ShiftID AS shift_id,
        StartDate AS start_date,
        EndDate AS end_date,
        ModifiedDate AS modified_date,
        QR_TIMESTAMP AS qr_timestamp,
        -- Derived fields
        -- Calculate duration in days
        DATEDIFF(DAY, StartDate, COALESCE(EndDate, CURRENT_TIMESTAMP())) AS duration_days,
        -- Calculate duration in months
        DATEDIFF(MONTH, StartDate, COALESCE(EndDate, CURRENT_TIMESTAMP())) AS duration_months,
        -- Calculate duration in years
        DATEDIFF(YEAR, StartDate, COALESCE(EndDate, CURRENT_TIMESTAMP())) AS duration_years,
        -- Determine if current assignment
        CASE 
            WHEN EndDate IS NULL THEN 1
            ELSE 0
        END AS is_current_assignment,
        -- Assignment status
        CASE 
            WHEN EndDate IS NULL THEN 'Active'
            ELSE 'Inactive'
        END AS assignment_status
    FROM source_emp_dept_history
)

SELECT * FROM renamed
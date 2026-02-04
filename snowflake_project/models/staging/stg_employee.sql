-- models/staging/stg_employee.sql

{{ config(materialized='view') }}

with source_employee as (
    select * from {{ source('adventureworks_emp', 'EMPLOYEE') }}
),

source_person as (
    select * from {{ source('adventureworks_per', 'PERSON') }}
),

employee_with_person as (
    select
        e.BusinessEntityID,
        e.NationalIDNumber,
        e.LoginID,
        e.OrganizationNode,
        e.OrganizationLevel,
        e.JobTitle,
        e.BirthDate,
        e.MaritalStatus,
        e.Gender,
        e.HireDate,
        e.SalariedFlag,
        e.VacationHours,
        e.SickLeaveHours,
        e.CurrentFlag,

        p.PersonType,
        p.FirstName,
        p.MiddleName,
        p.LastName,
        p.NameStyle,
        p.Title,
        p.Suffix,
        p.EmailPromotion,

        e.RowGUID,
        e.ModifiedDate

        -- ⚠ remove QR_TIMESTAMP unless you have confirmed it exists
        -- , e.QR_TIMESTAMP

    from source_employee e
    inner join source_person p
        on e.BusinessEntityID = p.BusinessEntityID
),

renamed as (
    select
        BusinessEntityID as employee_id,
        NationalIDNumber as employee_number,
        LoginID as login_id,
        OrganizationNode as organization_node,
        OrganizationLevel as organization_level,
        JobTitle as job_title,
        BirthDate as birth_date,
        MaritalStatus as marital_status,
        Gender as gender,
        HireDate as hire_date,
        SalariedFlag as is_salaried,
        VacationHours as vacation_hours_balance,
        SickLeaveHours as sick_leave_hours_balance,
        CurrentFlag as is_current_employee,

        PersonType as person_type,
        FirstName as first_name,
        MiddleName as middle_name,
        LastName as last_name,
        Title as title,
        Suffix as suffix,
        EmailPromotion as email_promotion,

        RowGUID as row_guid,
        ModifiedDate as modified_date,

        concat(
            FirstName, ' ',
            case when MiddleName is not null then concat(MiddleName, ' ') else '' end,
            LastName
        ) as full_name

    from employee_with_person
)

select * from renamed

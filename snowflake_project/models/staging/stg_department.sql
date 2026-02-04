-- Staging model for Department table
-- This model cleans and standardizes raw department data from AdventureWorks

{{ config(materialized='table') }}

with source_department as (
    select
        DepartmentID as department_id,
        Name as department_name,
        GroupName as group_name,
        ModifiedDate as modified_date
    from {{ source('adventureworks', 'DEPARTMENT') }}
),

renamed as (
    select
        department_id,
        department_name,
        group_name,
        modified_date,

        -- Derived fields
        case
            when group_name like '%Manufacturing%' then 'Manufacturing'
            when group_name like '%Sales%' then 'Sales'
            when group_name like '%Research%' then 'Research & Development'
            when group_name like '%Executive%' then 'Executive'
            when group_name like '%Finance%' then 'Finance'
            else 'Other'
        end as department_type,

        -- Normalize department name
        upper(trim(department_name)) as department_name_normalized,

        -- Department group categorization
        case
            when group_name in ('Executive General and Administration', 'Finance', 'Human Resources') then 'Corporate'
            when group_name in ('Manufacturing', 'Production', 'Quality Assurance') then 'Operations'
            when group_name in ('Research and Development', 'Engineering') then 'Technical'
            when group_name = 'Sales' then 'Commercial'
            else 'Other'
        end as business_unit
    from source_department
)

select * from renamed

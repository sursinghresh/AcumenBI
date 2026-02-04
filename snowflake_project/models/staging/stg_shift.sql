-- Staging model for Shift table
-- This model cleans and standardizes raw shift data from AdventureWorks
-- models/staging/stg_shift.sql
{{ config(materialized='view') }}

with source_shift as (
    select * 
    from {{ source('adventureworks_shift', 'SHIFT') }}
),

cleaned as (
    select
        ShiftID as shift_id,
        Name as shift_name,

        -- Force TIME type (prevents timestamp parsing error)
        try_to_time(StartTime) as start_time,
        try_to_time(EndTime) as end_time,

        ModifiedDate as modified_date

    from source_shift
),

derived as (
    select
        *,
        -- duration in seconds; handle overnight shifts
        case
            when datediff('second', start_time, end_time) < 0
                then datediff('second', start_time, end_time) + 86400
            else datediff('second', start_time, end_time)
        end as duration_seconds,

        case
            when end_time < start_time then 1 else 0
        end as is_overnight_shift,

        case
  when start_time >= to_time('06:00:00') and start_time < to_time('12:00:00') then 'Morning'
  when start_time >= to_time('12:00:00') and start_time < to_time('18:00:00') then 'Afternoon'
  when start_time >= to_time('18:00:00') then 'Evening'
  else 'Night'
end as shift_type
    from cleaned
),

final as (
    select
        shift_id,
        shift_name,
        start_time,
        end_time,
        modified_date,
        duration_seconds / 3600.0 as duration_hours,
        duration_seconds / 60.0 as duration_minutes,
        shift_type,
        is_overnight_shift
    from derived
)

select * from final

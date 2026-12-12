-- current year (read from constants), with the agreed rules:
--   hourly rate  = most recent monthly salary / monthly_hours (160)
--   planned cost = SUM(planned_hours * factor) * AVERAGE hourly rate
--   actual cost  = SUM(allocated_hours * factor * that teacher's hourly rate)

SELECT cl.course_code   AS "Course Code",
       ci.instance_id   AS "Course Instance",
       ci.study_period  AS "Period",
       planned.hours    AS "Planned h",
       actual.hours     AS "Allocated h",
       ROUND(planned.hours
             * (SELECT AVG(s.amount)
                FROM salary s
                WHERE s.valid_from = (SELECT MAX(s2.valid_from)
                                      FROM salary s2
                                      WHERE s2.employment_id = s.employment_id))
             / (SELECT value FROM constants WHERE name = 'monthly_hours')
             / 1000, 1)                      AS "Planned Cost (KSEK)",
       ROUND(actual.weighted_salary
             / (SELECT value FROM constants WHERE name = 'monthly_hours')
             / 1000, 1)                      AS "Actual Cost (KSEK)"
FROM course_instance ci
JOIN course_layout cl ON cl.course_layout_id = ci.course_layout_id
LEFT JOIN (
        SELECT pa.instance_id,
               SUM(pa.planned_hours * ta.factor) AS hours
        FROM planned_activity pa
        JOIN teaching_activity ta ON ta.activity_name = pa.activity_name
        GROUP BY pa.instance_id
     ) AS planned ON planned.instance_id = ci.instance_id
LEFT JOIN (
        SELECT eaa.instance_id,
               SUM(eaa.allocated_hours * ta.factor) AS hours,
               SUM(eaa.allocated_hours * ta.factor * ls.amount) AS weighted_salary
        FROM employee_activity_allocation eaa
        JOIN teaching_activity ta ON ta.activity_name = eaa.activity_name
        JOIN (
                SELECT s.employment_id, s.amount
                FROM salary s
                WHERE s.valid_from = (SELECT MAX(s2.valid_from)
                                      FROM salary s2
                                      WHERE s2.employment_id = s.employment_id)
             ) AS ls ON ls.employment_id = eaa.employment_id
        GROUP BY eaa.instance_id
     ) AS actual ON actual.instance_id = ci.instance_id
WHERE ci.study_year = (SELECT value FROM constants WHERE name = 'current_year')
ORDER BY ci.study_period, ci.instance_id;


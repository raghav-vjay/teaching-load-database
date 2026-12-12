-- =====================================================================
--  IV1351 HT26 - Project Task 3, part 4: display query
--
--  Shows the course layout, course instance and allocations of every
--  teacher who is affected by the new activity Exercise, i.e. who has
--  Exercise hours allocated. All of the teacher's allocations are listed,
--  so the Exercise row can be seen next to the teacher's other work.
-- =====================================================================

SELECT p.first_name || ' ' || p.last_name           AS "Teacher",
       e.employment_id                              AS "Employment ID",
       cl.course_code                               AS "Course Code",
       cl.course_name                               AS "Course Name",
       cl.hp                                        AS "HP",
       cl.valid_from                                AS "Layout Valid From",
       ci.instance_id                               AS "Course Instance",
       ci.study_period                              AS "Period",
       ci.study_year                                AS "Year",
       eaa.activity_name                            AS "Activity",
       eaa.allocated_hours                          AS "Allocated Hours",
       ta.factor                                    AS "Factor",
       eaa.allocated_hours * ta.factor              AS "Hours incl. Factor"
FROM employee_activity_allocation eaa
JOIN employee          e  ON e.employment_id     = eaa.employment_id
JOIN person            p  ON p.personal_number   = e.personal_number
JOIN course_instance   ci ON ci.instance_id      = eaa.instance_id
JOIN course_layout     cl ON cl.course_layout_id = ci.course_layout_id
JOIN teaching_activity ta ON ta.activity_name    = eaa.activity_name
WHERE eaa.employment_id IN (SELECT employment_id
                              FROM employee_activity_allocation
                             WHERE activity_name = 'Exercise')
ORDER BY e.employment_id, ci.study_year, ci.study_period, ci.instance_id, eaa.activity_name;

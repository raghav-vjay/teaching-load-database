SELECT
    planned.course_code     AS "Course Code",
    planned.instance_id     AS "Course Instance ID",
    planned.hp              AS "HP",
    planned.study_period    AS "Period",
    planned.num_students    AS "#Students",
    planned.lecture_hours   AS "Lecture Hours",
    planned.tutorial_hours  AS "Tutorial Hours",
    planned.lab_hours       AS "Lab Hours",
    planned.seminar_hours   AS "Seminar Hours",
    planned.other_hours     AS "Other Overhead Hours",
    planned.admin_hours     AS "Admin",
    planned.exam_hours      AS "Exam",
    planned.lecture_hours + planned.tutorial_hours + planned.lab_hours
      + planned.seminar_hours + planned.other_hours
      + planned.admin_hours + planned.exam_hours AS "Total Hours"
FROM (
    SELECT
        cl.course_code,
        ci.instance_id,
        cl.hp,
        ci.study_period,
        ci.num_students,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'  		THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial' 		THEN pa.planned_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'      		THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'  		THEN pa.planned_hours * ta.factor ELSE 0 END)) AS seminar_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN pa.planned_hours * ta.factor ELSE 0 END)) AS other_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN pa.planned_hours * ta.factor ELSE 0 END)) AS admin_hours,
		ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN pa.planned_hours * ta.factor ELSE 0 END)) AS exam_hours
    FROM course_instance ci
    JOIN course_layout     cl ON cl.course_layout_id = ci.course_layout_id
    JOIN planned_activity  pa ON pa.instance_id      = ci.instance_id
    JOIN teaching_activity ta ON ta.activity_name    = pa.activity_name
    WHERE ci.study_year = 2025
    GROUP BY cl.course_code, ci.instance_id, cl.hp, ci.study_period, ci.num_students
) AS planned
ORDER BY planned.course_code, planned.instance_id;

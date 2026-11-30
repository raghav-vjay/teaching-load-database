SELECT
    allocations.course_code     AS "Course Code",
    allocations.instance_id     AS "Course Instance ID",
    allocations.hp              AS "HP",
    allocations.teacher_name    AS "Teacher's Name",
    allocations.job_title       AS "Designation",
    allocations.lecture_hours   AS "Lecture Hours",
    allocations.tutorial_hours  AS "Tutorial Hours",
    allocations.lab_hours       AS "Lab Hours",
    allocations.seminar_hours   AS "Seminar Hours",
    allocations.other_hours     AS "Other Overhead Hours",
    allocations.admin_hours     AS "Admin",
    allocations.exam_hours      AS "Exam",
    allocations.lecture_hours + allocations.tutorial_hours + allocations.lab_hours
      + allocations.seminar_hours + allocations.other_hours
      + allocations.admin_hours + allocations.exam_hours AS "Total Hours"
FROM (
    SELECT
        cl.course_code,
        ci.instance_id,
        cl.hp,
        CONCAT(p.first_name, ' ', p.last_name) AS teacher_name,
		jt.job_title,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'  		THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial' 		THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'      		THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'  		THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS seminar_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS other_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS admin_hours,
		ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS exam_hours
    FROM person             p
    JOIN employee                       e ON e.personal_number    = p.personal_number
    JOIN job_title                     jt ON jt.job_title         = e.job_title
    JOIN employee_activity_allocation eaa ON eaa.employment_id    = e.employment_id
	JOIN planned_activity              pa ON pa.instance_id       = eaa.instance_id  AND  pa.activity_name = eaa.activity_name
	JOIN course_instance               ci ON ci.instance_id       = pa.instance_id
	JOIN course_layout                 cl ON cl.course_layout_id  = ci.course_layout_id
	JOIN teaching_activity             ta ON ta.activity_name     = pa.activity_name
    WHERE ci.study_year = 2025
    GROUP BY cl.course_code, ci.instance_id, cl.hp, CONCAT(p.first_name, ' ',p.last_name), jt.job_title
) AS allocations
ORDER BY allocations.course_code, allocations.instance_id;

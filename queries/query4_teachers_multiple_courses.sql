SELECT
    e.employment_id AS "Employment ID",
	CONCAT(p.first_name, ' ', p.last_name) AS "Teacher's Name",
	ci.study_period AS "Period",
	COUNT(DISTINCT ci.instance_id) AS "No of Courses"
FROM person            p
JOIN employee                         e ON e.personal_number = p.personal_number
JOIN employee_activity_allocation   eaa ON eaa.employment_id = e.employment_id
JOIN course_instance                 ci ON ci.instance_id = eaa.instance_id
WHERE ci.study_year = 2025 AND ci.study_period = 'P1' 
GROUP BY e.employment_id, CONCAT(p.first_name, ' ', p.last_name), ci.study_period
HAVING COUNT(DISTINCT ci.instance_id) > 1
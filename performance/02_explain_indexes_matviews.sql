--############################### PART 1 ###############################
EXPLAIN ANALYZE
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
    SELECT cl.course_code, ci.instance_id, cl.hp, ci.study_period, ci.num_students,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN pa.planned_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN pa.planned_hours * ta.factor ELSE 0 END)) AS seminar_hours,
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

--############################### PART 2 ###############################
EXPLAIN ANALYZE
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
    SELECT cl.course_code, ci.instance_id, cl.hp,
        CONCAT(p.first_name, ' ', p.last_name) AS teacher_name, jt.job_title,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS seminar_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS other_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS admin_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS exam_hours
    FROM person             p
    JOIN employee                       e ON e.personal_number    = p.personal_number
    JOIN job_title                     jt ON jt.job_title         = e.job_title
    JOIN employee_activity_allocation eaa ON eaa.employment_id    = e.employment_id
    JOIN planned_activity              pa ON pa.instance_id       = eaa.instance_id AND pa.activity_name = eaa.activity_name
    JOIN course_instance               ci ON ci.instance_id       = pa.instance_id
    JOIN course_layout                 cl ON cl.course_layout_id  = ci.course_layout_id
    JOIN teaching_activity             ta ON ta.activity_name     = pa.activity_name
    WHERE ci.study_year = 2025
    GROUP BY cl.course_code, ci.instance_id, cl.hp, CONCAT(p.first_name, ' ', p.last_name), jt.job_title
) AS allocations
ORDER BY allocations.course_code, allocations.instance_id;

--############################### PART 3 ###############################
EXPLAIN ANALYZE
SELECT
    allocations.course_code     AS "Course Code",
    allocations.instance_id     AS "Course Instance ID",
    allocations.hp              AS "HP",
    allocations.study_period    AS "Period",
    allocations.teacher_name    AS "Teacher's Name",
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
    SELECT cl.course_code, ci.instance_id, cl.hp, ci.study_period,
        CONCAT(p.first_name, ' ', p.last_name) AS teacher_name,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS seminar_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS other_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS admin_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS exam_hours
    FROM person             p
    JOIN employee                       e ON e.personal_number    = p.personal_number
    JOIN employee_activity_allocation eaa ON eaa.employment_id    = e.employment_id
    JOIN planned_activity              pa ON pa.instance_id       = eaa.instance_id AND pa.activity_name = eaa.activity_name
    JOIN course_instance               ci ON ci.instance_id       = pa.instance_id
    JOIN course_layout                 cl ON cl.course_layout_id  = ci.course_layout_id
    JOIN teaching_activity             ta ON ta.activity_name     = pa.activity_name
    WHERE ci.study_year = 2025 AND p.first_name = 'Cecilia' AND p.last_name = 'Carlsson'
    GROUP BY cl.course_code, ci.instance_id, cl.hp, ci.study_period, CONCAT(p.first_name, ' ', p.last_name)
) AS allocations
ORDER BY allocations.course_code, allocations.instance_id;

--############################### PART 4 ###############################
EXPLAIN ANALYZE
SELECT
    p.instance_id                            AS "Course Instance ID",
    ROUND(p.planned_total)                   AS "Planned Hours",
    ROUND(a.allocated_total)                 AS "Allocated Hours",
    ROUND(100.0 * ABS(a.allocated_total - p.planned_total) / p.planned_total, 1) AS "Diff %"
FROM
    (SELECT pa.instance_id, SUM(pa.planned_hours * ta.factor) AS planned_total
     FROM planned_activity pa
     JOIN teaching_activity ta ON ta.activity_name = pa.activity_name
     GROUP BY pa.instance_id) AS p
JOIN
    (SELECT eaa.instance_id, SUM(eaa.allocated_hours * ta.factor) AS allocated_total
     FROM employee_activity_allocation eaa
     JOIN teaching_activity ta ON ta.activity_name = eaa.activity_name
     GROUP BY eaa.instance_id) AS a
  ON a.instance_id = p.instance_id
WHERE ABS(a.allocated_total - p.planned_total) > 0.15 * p.planned_total
ORDER BY p.instance_id;

--############################### PART 5 ###############################
EXPLAIN ANALYZE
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
HAVING COUNT(DISTINCT ci.instance_id) > 1;

--############################### PART 6 ###############################
CREATE INDEX idx_ci_year_period ON course_instance (study_year, study_period);

--############################### PART 7 ###############################
CREATE INDEX idx_person_name ON person (last_name, first_name);

--############################### PART 8 ###############################
CREATE INDEX idx_eaa_instance ON employee_activity_allocation (instance_id);

--############################### PART 9 ###############################
CREATE MATERIALIZED VIEW mv_q1_planned AS
SELECT cl.course_code, ci.instance_id, cl.hp, ci.study_period, ci.study_year, ci.num_students,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lecture_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN pa.planned_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN pa.planned_hours * ta.factor ELSE 0 END)) AS lab_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN pa.planned_hours * ta.factor ELSE 0 END)) AS seminar_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN pa.planned_hours * ta.factor ELSE 0 END)) AS other_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN pa.planned_hours * ta.factor ELSE 0 END)) AS admin_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN pa.planned_hours * ta.factor ELSE 0 END)) AS exam_hours
FROM course_instance ci
JOIN course_layout     cl ON cl.course_layout_id = ci.course_layout_id
JOIN planned_activity  pa ON pa.instance_id      = ci.instance_id
JOIN teaching_activity ta ON ta.activity_name    = pa.activity_name
GROUP BY cl.course_code, ci.instance_id, cl.hp, ci.study_period, ci.study_year, ci.num_students;

--############################### PART 10 ###############################
CREATE INDEX idx_mv_q1 ON mv_q1_planned (study_year);

--############################### PART 11 ###############################
CREATE MATERIALIZED VIEW mv_q2_teacher_instance AS
SELECT cl.course_code, ci.instance_id, cl.hp, ci.study_year,
    CONCAT(p.first_name, ' ', p.last_name) AS teacher_name, jt.job_title,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lecture_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lab_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS seminar_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS other_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS admin_hours,
    ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS exam_hours
FROM person             p
JOIN employee                       e ON e.personal_number    = p.personal_number
JOIN job_title                     jt ON jt.job_title         = e.job_title
JOIN employee_activity_allocation eaa ON eaa.employment_id    = e.employment_id
JOIN planned_activity              pa ON pa.instance_id       = eaa.instance_id AND pa.activity_name = eaa.activity_name
JOIN course_instance               ci ON ci.instance_id       = pa.instance_id
JOIN course_layout                 cl ON cl.course_layout_id  = ci.course_layout_id
JOIN teaching_activity             ta ON ta.activity_name     = pa.activity_name
GROUP BY cl.course_code, ci.instance_id, cl.hp, ci.study_year, CONCAT(p.first_name, ' ', p.last_name), jt.job_title;

--############################### PART 12 ###############################
CREATE INDEX idx_mv_q2 ON mv_q2_teacher_instance (study_year);

--############################### PART 13 ###############################
CREATE MATERIALIZED VIEW mv_q4_instance_hours AS
SELECT p.instance_id, p.planned_total, a.allocated_total
FROM (SELECT pa.instance_id, SUM(pa.planned_hours * ta.factor) AS planned_total
      FROM planned_activity pa JOIN teaching_activity ta ON ta.activity_name = pa.activity_name
      GROUP BY pa.instance_id) AS p
JOIN (SELECT eaa.instance_id, SUM(eaa.allocated_hours * ta.factor) AS allocated_total
      FROM employee_activity_allocation eaa JOIN teaching_activity ta ON ta.activity_name = eaa.activity_name
      GROUP BY eaa.instance_id) AS a ON a.instance_id = p.instance_id;

--############################### PART 14 ###############################
CREATE MATERIALIZED VIEW mv_q5_teacher_period AS
SELECT e.employment_id,
       CONCAT(p.first_name, ' ', p.last_name) AS teacher_name,
       ci.study_year, ci.study_period,
       COUNT(DISTINCT ci.instance_id) AS num_instances
FROM person p
JOIN employee e                       ON e.personal_number = p.personal_number
JOIN employee_activity_allocation eaa ON eaa.employment_id = e.employment_id
JOIN course_instance ci               ON ci.instance_id    = eaa.instance_id
GROUP BY e.employment_id, CONCAT(p.first_name, ' ', p.last_name), ci.study_year, ci.study_period;

--############################### PART 15 ###############################
CREATE INDEX idx_mv_q5 ON mv_q5_teacher_period (study_year, study_period);

--############################### PART 16 ###############################
EXPLAIN ANALYZE
SELECT course_code AS "Course Code", instance_id AS "Course Instance ID", hp AS "HP",
       study_period AS "Period", num_students AS "#Students",
       lecture_hours AS "Lecture Hours", tutorial_hours AS "Tutorial Hours", lab_hours AS "Lab Hours",
       seminar_hours AS "Seminar Hours", other_hours AS "Other Overhead Hours",
       admin_hours AS "Admin", exam_hours AS "Exam",
       lecture_hours + tutorial_hours + lab_hours + seminar_hours + other_hours + admin_hours + exam_hours AS "Total Hours"
FROM mv_q1_planned
WHERE study_year = 2025
ORDER BY course_code, instance_id;

--############################### PART 17 ###############################
EXPLAIN ANALYZE
SELECT course_code AS "Course Code", instance_id AS "Course Instance ID", hp AS "HP",
       teacher_name AS "Teacher's Name", job_title AS "Designation",
       lecture_hours AS "Lecture Hours", tutorial_hours AS "Tutorial Hours", lab_hours AS "Lab Hours",
       seminar_hours AS "Seminar Hours", other_hours AS "Other Overhead Hours",
       admin_hours AS "Admin", exam_hours AS "Exam",
       lecture_hours + tutorial_hours + lab_hours + seminar_hours + other_hours + admin_hours + exam_hours AS "Total Hours"
FROM mv_q2_teacher_instance
WHERE study_year = 2025
ORDER BY course_code, instance_id;

--############################### PART 18 ###############################
EXPLAIN ANALYZE
SELECT
    allocations.course_code     AS "Course Code",
    allocations.instance_id     AS "Course Instance ID",
    allocations.hp              AS "HP",
    allocations.study_period    AS "Period",
    allocations.teacher_name    AS "Teacher's Name",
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
    SELECT cl.course_code, ci.instance_id, cl.hp, ci.study_period,
        CONCAT(p.first_name, ' ', p.last_name) AS teacher_name,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lecture'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lecture_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Tutorial'       THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS tutorial_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Lab'            THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS lab_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Seminar'        THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS seminar_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Others'         THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS other_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Administration' THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS admin_hours,
        ROUND(SUM(CASE WHEN ta.activity_name = 'Examination'    THEN eaa.allocated_hours * ta.factor ELSE 0 END)) AS exam_hours
    FROM person             p
    JOIN employee                       e ON e.personal_number    = p.personal_number
    JOIN employee_activity_allocation eaa ON eaa.employment_id    = e.employment_id
    JOIN planned_activity              pa ON pa.instance_id       = eaa.instance_id AND pa.activity_name = eaa.activity_name
    JOIN course_instance               ci ON ci.instance_id       = pa.instance_id
    JOIN course_layout                 cl ON cl.course_layout_id  = ci.course_layout_id
    JOIN teaching_activity             ta ON ta.activity_name     = pa.activity_name
    WHERE ci.study_year = 2025 AND p.first_name = 'Cecilia' AND p.last_name = 'Carlsson'
    GROUP BY cl.course_code, ci.instance_id, cl.hp, ci.study_period, CONCAT(p.first_name, ' ', p.last_name)
) AS allocations
ORDER BY allocations.course_code, allocations.instance_id;

--############################### PART 19 ###############################
EXPLAIN ANALYZE
SELECT instance_id AS "Course Instance ID",
       ROUND(planned_total)   AS "Planned Hours",
       ROUND(allocated_total) AS "Allocated Hours",
       ROUND(100.0 * ABS(allocated_total - planned_total) / planned_total, 1) AS "Diff %"
FROM mv_q4_instance_hours
WHERE ABS(allocated_total - planned_total) > 0.15 * planned_total
ORDER BY instance_id;

--############################### PART 20 ###############################
EXPLAIN ANALYZE
SELECT employment_id AS "Employment ID", teacher_name AS "Teacher's Name",
       study_period AS "Period", num_instances AS "No of Courses"
FROM mv_q5_teacher_period
WHERE study_year = 2025 AND study_period = 'P1' AND num_instances > 1;

--############################### PART 21 ###############################
EXPLAIN ANALYZE
SELECT
    e.employment_id,
    CONCAT(p.first_name, ' ', p.last_name) AS teacher_name,
    ci.study_period,
    COUNT(DISTINCT ci.instance_id) AS num_instances
FROM person            p
JOIN employee                         e ON e.personal_number = p.personal_number
JOIN employee_activity_allocation   eaa ON eaa.employment_id = e.employment_id
JOIN course_instance                 ci ON ci.instance_id = eaa.instance_id
WHERE ci.study_year = 2025 AND ci.study_period = 'P1'
GROUP BY e.employment_id, CONCAT(p.first_name, ' ', p.last_name), ci.study_period
HAVING COUNT(DISTINCT ci.instance_id) > 1;

--############################### PART 22 ###############################
SELECT 'live' AS source,
       (SELECT COUNT(DISTINCT ci.instance_id)
          FROM employee_activity_allocation eaa
          JOIN course_instance ci ON ci.instance_id = eaa.instance_id
         WHERE eaa.employment_id = 'EMP002' AND ci.study_year = 2025 AND ci.study_period = 'P1') AS p1_2025_count
UNION ALL
SELECT 'matview',
       COALESCE((SELECT num_instances FROM mv_q5_teacher_period
                  WHERE employment_id = 'EMP002' AND study_year = 2025 AND study_period = 'P1'), 0);

--############################### PART 23 ###############################
INSERT INTO employee_activity_allocation (employment_id, instance_id, activity_name, allocated_hours) VALUES
    ('EMP002','2025-50413','Lecture',10),
    ('EMP002','2025-50600','Lecture',10);

--############################### PART 24 ###############################
SELECT 'live' AS source,
       (SELECT COUNT(DISTINCT ci.instance_id)
          FROM employee_activity_allocation eaa
          JOIN course_instance ci ON ci.instance_id = eaa.instance_id
         WHERE eaa.employment_id = 'EMP002' AND ci.study_year = 2025 AND ci.study_period = 'P1') AS p1_2025_count
UNION ALL
SELECT 'matview',
       COALESCE((SELECT num_instances FROM mv_q5_teacher_period
                  WHERE employment_id = 'EMP002' AND study_year = 2025 AND study_period = 'P1'), 0);

--############################### PART 25 ###############################
REFRESH MATERIALIZED VIEW mv_q5_teacher_period;

--############################### PART 26 ###############################
SELECT 'live' AS source,
       (SELECT COUNT(DISTINCT ci.instance_id)
          FROM employee_activity_allocation eaa
          JOIN course_instance ci ON ci.instance_id = eaa.instance_id
         WHERE eaa.employment_id = 'EMP002' AND ci.study_year = 2025 AND ci.study_period = 'P1') AS p1_2025_count
UNION ALL
SELECT 'matview',
       COALESCE((SELECT num_instances FROM mv_q5_teacher_period
                  WHERE employment_id = 'EMP002' AND study_year = 2025 AND study_period = 'P1'), 0);

--############################### PART 27 ###############################
DELETE FROM employee_activity_allocation
 WHERE employment_id = 'EMP002' AND instance_id IN ('2025-50413','2025-50600') AND activity_name = 'Lecture';

--############################### PART 28 ###############################
REFRESH MATERIALIZED VIEW mv_q5_teacher_period;
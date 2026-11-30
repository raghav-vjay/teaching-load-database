ALTER TABLE employee_activity_allocation DISABLE TRIGGER check_max_instances_per_period;

-- ---- 12,500 teachers (person first, then employee) ----------------------
INSERT INTO person (personal_number, first_name, last_name, phone_number, address_id)
SELECT '90' || t, 'Teacher', 'Bulk' || t, '070-' || t, (SELECT min(address_id) FROM address)
FROM generate_series(1,12500) AS t;

-- department by even/odd, job title by modulo 4
INSERT INTO employee (employment_id, personal_number, department_name, job_title, supervisor_id)
SELECT 'BLK' || t, '90' || t,
       CASE WHEN t % 2 = 0 THEN 'Computer Science' ELSE 'Mathematics' END,
       CASE t % 4 WHEN 0 THEN 'Professor'
                  WHEN 1 THEN 'Senior Lecturer'
                  WHEN 2 THEN 'Lecturer'
                  ELSE 'Teaching Assistant' END,
       NULL
FROM generate_series(1,12500) AS t;

-- ---- 10,000 courses + 10,000 layouts ------------------------------------
INSERT INTO course (course_code)
SELECT 'C' || j FROM generate_series(1,10000) AS j;

INSERT INTO course_layout (course_code, course_name, min_students, max_students, hp, valid_from)
SELECT 'C' || j, 'Bulk Course ' || j, 40, 400, 7.5, DATE '2025-01-01'
FROM generate_series(1,10000) AS j
ORDER BY j;

-- ---- 50,000 instances (5 per layout, spread over the 4 periods) ---------
INSERT INTO course_instance (instance_id, course_layout_id, num_students, study_period, study_year)
SELECT 'BLK' || g,
       (SELECT course_layout_id FROM course_layout WHERE course_code = 'C' || ((g-1)/5 + 1)),
       40 + (g % 361),
       CASE (g-1) % 4 WHEN 0 THEN 'P1' WHEN 1 THEN 'P2' WHEN 2 THEN 'P3' ELSE 'P4' END,
       2025
FROM generate_series(1,50000) AS g;

-- ---- 250,000 planned activities (each instance x 5 activity types) ------
INSERT INTO planned_activity (instance_id, activity_name, planned_hours)
SELECT 'BLK' || g,
       CASE a WHEN 1 THEN 'Lecture' WHEN 2 THEN 'Lab' WHEN 3 THEN 'Tutorial'
              WHEN 4 THEN 'Seminar' ELSE 'Others' END,
       20 + ((g + a) % 40)
FROM generate_series(1,50000) AS g, generate_series(1,5) AS a;

-- ---- 1,000,000 allocations (50,000 instances x 4 teachers x 5 activities)
INSERT INTO employee_activity_allocation (employment_id, instance_id, activity_name, allocated_hours)
SELECT 'BLK' || ( (( (g-1)/4 + s*3125 ) % 12500) + 1 ),
       'BLK' || g,
       CASE a WHEN 1 THEN 'Lecture' WHEN 2 THEN 'Lab' WHEN 3 THEN 'Tutorial'
              WHEN 4 THEN 'Seminar' ELSE 'Others' END,
       ( ROUND( (20 + ((g + a) % 40)) / 4.0
                * CASE WHEN g % 10 = 0 THEN 0.7
                       WHEN g % 10 = 5 THEN 1.3
                       ELSE 1.0 END ) )::int
FROM generate_series(1,50000) AS g,
     generate_series(0,3)     AS s,
     generate_series(1,5)     AS a;

ALTER TABLE employee_activity_allocation ENABLE TRIGGER check_max_instances_per_period;
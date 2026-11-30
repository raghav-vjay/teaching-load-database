-- =====================================================================
--  IV1351 HT26 - Project Task 1
--  Sample data  (insert.sql)   -- run after create.sql
--
--  * Reproduces the project's Table 1/2/3 example data exactly
--    (IV1351 2025-50273 -> exam 177, admin 83; IX1500 2025-50413 -> 141/73).
--  * Demonstrates HG versioning  (IV1351 has a 7.5 and a 15.0 layout;
--    the 2025 instance resolves 7.5, a 2026 instance resolves 15.0).
--  * Demonstrates salary history, skills, supervisor hierarchy, manager.
--  * Stays within the "max 4 instances per teacher per period" trigger.
--
--  Everything runs in ONE transaction so the DEFERRABLE manager FK
--  (department.manager_id -> employee) is validated at COMMIT.
--  No values are inserted for IDENTITY columns (course_layout_id,
--  address_id); foreign keys are resolved with sub-SELECTs on natural keys.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
--  Constants, lookups
-- ---------------------------------------------------------------------
INSERT INTO constants (name, value) VALUES
    ('max_instances_per_period', 4);

INSERT INTO teaching_activity (activity_name, factor) VALUES
    ('Lecture',        3.6),
    ('Lab',            2.4),
    ('Tutorial',       2.4),
    ('Seminar',        1.8),
    ('Examination',    1.0),
    ('Administration', 1.0),
    ('Others',         1.0);

INSERT INTO job_title (job_title) VALUES
    ('Professor'),
    ('Senior Lecturer'),
    ('Lecturer'),
    ('Teaching Assistant'),
    ('Head of Department');

-- ---------------------------------------------------------------------
--  Addresses  (referenced by persons; address_id is generated)
-- ---------------------------------------------------------------------
INSERT INTO address (street, zip_code, city) VALUES
    ('Lindstedtsvagen 3',          '11428', 'Stockholm'),
    ('Drottning Kristinas vag 15', '11428', 'Stockholm'),
    ('Valhallavagen 79',           '11428', 'Stockholm'),
    ('Brinellvagen 8',             '11428', 'Stockholm');

-- ---------------------------------------------------------------------
--  Persons  (one per employee; address resolved by its unique street)
-- ---------------------------------------------------------------------
INSERT INTO person (personal_number, first_name, last_name, phone_number, address_id) VALUES
    ('197001011111','Anna',   'Andersson','070-1000001',(SELECT address_id FROM address WHERE street='Lindstedtsvagen 3')),
    ('197102022222','Bjorn',  'Berg',     '070-1000002',(SELECT address_id FROM address WHERE street='Drottning Kristinas vag 15')),
    ('197203033333','Cecilia','Carlsson', '070-1000003',(SELECT address_id FROM address WHERE street='Valhallavagen 79')),
    ('197304044444','David',  'Dahl',     '070-1000004',(SELECT address_id FROM address WHERE street='Brinellvagen 8')),
    ('197405055555','Eva',    'Ek',       '070-1000005',(SELECT address_id FROM address WHERE street='Lindstedtsvagen 3')),
    ('197506066666','Fredrik','Falk',     '070-1000006',(SELECT address_id FROM address WHERE street='Valhallavagen 79'));

-- ---------------------------------------------------------------------
--  Departments  (manager_id points to an employee inserted below;
--  the deferrable FK is validated at COMMIT)
-- ---------------------------------------------------------------------
INSERT INTO department (department_name, manager_id) VALUES
    ('Computer Science', 'EMP001'),
    ('Mathematics',      'EMP005');

-- ---------------------------------------------------------------------
--  Employees  (single statement: the self-referencing supervisor FK is
--  validated at end of statement, so rows may reference each other)
-- ---------------------------------------------------------------------
INSERT INTO employee (employment_id, personal_number, department_name, job_title, supervisor_id) VALUES
    ('EMP001','197001011111','Computer Science','Head of Department', NULL),
    ('EMP005','197405055555','Mathematics',     'Head of Department', NULL),
    ('EMP002','197102022222','Computer Science','Senior Lecturer',    'EMP001'),
    ('EMP003','197203033333','Computer Science','Lecturer',           'EMP001'),
    ('EMP006','197506066666','Mathematics',     'Lecturer',           'EMP005'),
    ('EMP004','197304044444','Computer Science','Teaching Assistant', 'EMP002');

-- ---------------------------------------------------------------------
--  Salary history  (monthly amounts). EMP001 has two rows -> a raise,
--  demonstrating that past periods resolve the salary that applied then.
-- ---------------------------------------------------------------------
INSERT INTO salary (employment_id, valid_from, amount) VALUES
    ('EMP001', DATE '2024-01-01', 62000.00),
    ('EMP001', DATE '2025-07-01', 68000.00),
    ('EMP002', DATE '2024-01-01', 54000.00),
    ('EMP003', DATE '2024-01-01', 48000.00),
    ('EMP004', DATE '2024-01-01', 32000.00),
    ('EMP005', DATE '2024-01-01', 61000.00),
    ('EMP006', DATE '2024-01-01', 47000.00);

-- ---------------------------------------------------------------------
--  Employee skills  (multivalued)
-- ---------------------------------------------------------------------
INSERT INTO employee_skill (employment_id, skill) VALUES
    ('EMP001','Databases'),
    ('EMP001','Algorithms'),
    ('EMP002','Databases'),
    ('EMP002','Programming'),
    ('EMP003','Operating Systems'),
    ('EMP004','Programming'),
    ('EMP005','Discrete Mathematics'),
    ('EMP006','Discrete Mathematics');

-- ---------------------------------------------------------------------
--  Courses
-- ---------------------------------------------------------------------
INSERT INTO course (course_code) VALUES ('IV1351'), ('IX1500');

-- ---------------------------------------------------------------------
--  Course layout versions (HG versioning)
--    IV1351: v1 HP 7.5 (from 2025-01-01), v2 HP 15.0 (from 2026-01-01)
--    IX1500: single version HP 7.5
-- ---------------------------------------------------------------------
INSERT INTO course_layout (course_code, course_name, min_students, max_students, hp, valid_from) VALUES
    ('IV1351','Data Storage Paradigms', 50, 250,  7.5, DATE '2025-01-01'),
    ('IV1351','Data Storage Paradigms', 50, 250, 15.0, DATE '2026-01-01'),
    ('IX1500','Discrete Mathematics',   50, 150,  7.5, DATE '2025-01-01');

-- ---------------------------------------------------------------------
--  Course instances
--    2025-50273 : IV1351 P2 2025, 200 students -> uses the 7.5 version
--                 (reproduces Table 3: exam 177, admin 83)
--    2025-50413 : IX1500 P1 2025, 150 students (exam 141, admin 73)
--    2026-60001 : IV1351 P2 2026, 200 students -> uses the 15.0 version
--                 (same course, correct HP per period = versioning)
-- ---------------------------------------------------------------------
INSERT INTO course_instance (instance_id, course_layout_id, num_students, study_period, study_year) VALUES
    ('2025-50273',
        (SELECT course_layout_id FROM course_layout WHERE course_code='IV1351' AND valid_from=DATE '2025-01-01'),
        200, 'P2', 2025),
    ('2025-50413',
        (SELECT course_layout_id FROM course_layout WHERE course_code='IX1500' AND valid_from=DATE '2025-01-01'),
        150, 'P1', 2025),
    ('2026-60001',
        (SELECT course_layout_id FROM course_layout WHERE course_code='IV1351' AND valid_from=DATE '2026-01-01'),
        200, 'P2', 2026);

-- ---------------------------------------------------------------------
--  Planned activities  (Table 3 planned hours; exam/admin NOT stored)
-- ---------------------------------------------------------------------
INSERT INTO planned_activity (instance_id, activity_name, planned_hours) VALUES
    -- IV1351 2025-50273
    ('2025-50273','Lecture',  20),
    ('2025-50273','Tutorial', 80),
    ('2025-50273','Lab',      40),
    ('2025-50273','Seminar',  80),
    ('2025-50273','Others',  650),
    -- IX1500 2025-50413
    ('2025-50413','Lecture',  44),
    ('2025-50413','Seminar',  64),
    ('2025-50413','Others',  200),
    -- IV1351 2026-60001 (the 15.0 version offering)
    ('2026-60001','Lecture',  24),
    ('2026-60001','Lab',      48);

-- ---------------------------------------------------------------------
--  Allocations  (teacher -> planned activity, with hours).
--  Each teacher stays well within 4 instances per period.
-- ---------------------------------------------------------------------
INSERT INTO employee_activity_allocation (employment_id, instance_id, activity_name, allocated_hours) VALUES
    -- IV1351 2025-50273 (P2 2025)
    ('EMP002','2025-50273','Lecture',  20),
    ('EMP002','2025-50273','Seminar',  80),
    ('EMP003','2025-50273','Lab',      40),
    ('EMP004','2025-50273','Tutorial', 80),
    -- IX1500 2025-50413 (P1 2025)
    ('EMP006','2025-50413','Lecture',  44),
    ('EMP005','2025-50413','Seminar',  64),
    -- IV1351 2026-60001 (P2 2026)
    ('EMP002','2026-60001','Lecture',  24),
    ('EMP003','2026-60001','Lab',      48);

COMMIT;

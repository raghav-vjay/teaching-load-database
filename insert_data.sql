-- =====================================================================
--  IV1351 HT26 - Project Task 1 + Task 2 + Task 3
--  Sample data  (insert_data.sql)
--  Run after create_database.sql AND triggers.sql: the triggers
--  create the examination and administration hours (see section 5).
--
--  TASK 3 CHANGES (search for "TASK 3"):
--      - examination and administration hours are no longer inserted by
--        this script. The trigger create_exam_admin_hours creates them when
--        a course instance is inserted, and recalculate_exam_admin_hours
--        keeps them up to date when the number of students changes, so
--        they can never be out of date (feedback on Task 2).
--      - constants: monthly_hours = 160 (monthly salary / 160 = hourly rate)
--                   current_year  = 2025 (the year the program reports on)
--      - salary rows added for EMP007 (Gita) and EMP008 (Hassan), who had
--        allocations but no salary, so their work counted as 0 SEK.
--      - part 3: three more 2025 P1 instances (2025-50604, -50605, -50606).
--        Fredrik (EMP006) then teaches 3 instances in P1 2025, so the demo can
--        allocate him a 4th (allowed) and a 5th (rejected: max 4 per period).
--        The Lecture hours of 2025-50605 and 2025-50606 are left unallocated
--        for that demo.
--
--  * Original Task 1 data (same values as before).
--  * Task 2 additions:
--      - administration & examination hours are created as planned_activity
--        records and allocated to teachers.
--      - the exam/admin hours follow the course rules:
--            Examination    = 32 + 0.725 * #students
--            Administration = 2 * HP + 28 + 0.2 * #students   (rounded)
--        (in Task 3 they are created by a trigger, see section 5)
--      - extra teachers / courses / instances / allocations so every Task 2
--        query returns representative results.
--
--  Order of phases:
--     1. lookups   2. people   3. courses/layouts/instances
--     4. planned activities (the five directly-planned activities)
--     5. exam/admin planned rows: created by the trigger, not by this script
--     6. allocations (teachers -> activities, incl. exam/admin)
--  Everything runs in ONE transaction so the DEFERRABLE manager FK
--  (department.manager_id -> employee) is validated at COMMIT.
-- =====================================================================

BEGIN;

-- =====================================================================
--  1. LOOKUPS
-- =====================================================================
INSERT INTO constants (name, value) VALUES
    ('max_instances_per_period', 4),
    ('monthly_hours',          160),   -- TASK 3: hourly rate = monthly salary / 160
    ('current_year',          2025);   -- TASK 3: the "current year" the program reports on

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

-- =====================================================================
--  2. PEOPLE  (6 original + 2 added for Task 2 variation)
-- =====================================================================
INSERT INTO address (street, zip_code, city) VALUES
    ('Lindstedtsvagen 3',          '11428', 'Stockholm'),
    ('Drottning Kristinas vag 15', '11428', 'Stockholm'),
    ('Valhallavagen 79',           '11428', 'Stockholm'),
    ('Brinellvagen 8',             '11428', 'Stockholm');

INSERT INTO person (personal_number, first_name, last_name, phone_number, address_id) VALUES
    ('197001011111','Anna',   'Andersson','070-1000001',(SELECT address_id FROM address WHERE street='Lindstedtsvagen 3')),
    ('197102022222','Bjorn',  'Berg',     '070-1000002',(SELECT address_id FROM address WHERE street='Drottning Kristinas vag 15')),
    ('197203033333','Cecilia','Carlsson', '070-1000003',(SELECT address_id FROM address WHERE street='Valhallavagen 79')),
    ('197304044444','David',  'Dahl',     '070-1000004',(SELECT address_id FROM address WHERE street='Brinellvagen 8')),
    ('197405055555','Eva',    'Ek',       '070-1000005',(SELECT address_id FROM address WHERE street='Lindstedtsvagen 3')),
    ('197506066666','Fredrik','Falk',     '070-1000006',(SELECT address_id FROM address WHERE street='Valhallavagen 79')),
    ('198001010007','Gita',   'Gupta',    '070-1000007',(SELECT address_id FROM address WHERE street='Lindstedtsvagen 3')),
    ('198202020008','Hassan', 'Hami',     '070-1000008',(SELECT address_id FROM address WHERE street='Valhallavagen 79'));

INSERT INTO department (department_name, manager_id) VALUES
    ('Computer Science', 'EMP001'),
    ('Mathematics',      'EMP005');

INSERT INTO employee (employment_id, personal_number, department_name, job_title, supervisor_id) VALUES
    ('EMP001','197001011111','Computer Science','Head of Department', NULL),
    ('EMP005','197405055555','Mathematics',     'Head of Department', NULL),
    ('EMP002','197102022222','Computer Science','Senior Lecturer',    'EMP001'),
    ('EMP003','197203033333','Computer Science','Lecturer',           'EMP001'),
    ('EMP006','197506066666','Mathematics',     'Lecturer',           'EMP005'),
    ('EMP004','197304044444','Computer Science','Teaching Assistant', 'EMP002'),
    ('EMP007','198001010007','Computer Science','Lecturer',           'EMP001'),
    ('EMP008','198202020008','Mathematics',     'Senior Lecturer',    'EMP005');

INSERT INTO salary (employment_id, valid_from, amount) VALUES
    ('EMP001', DATE '2024-01-01', 62000.00),
    ('EMP001', DATE '2025-07-01', 68000.00),
    ('EMP002', DATE '2024-01-01', 54000.00),
    ('EMP003', DATE '2024-01-01', 48000.00),
    ('EMP004', DATE '2024-01-01', 32000.00),
    ('EMP005', DATE '2024-01-01', 61000.00),
    ('EMP006', DATE '2024-01-01', 47000.00),
    ('EMP007', DATE '2024-01-01', 47500.00),   -- TASK 3: Gita had no salary
    ('EMP008', DATE '2024-01-01', 55000.00);   -- TASK 3: Hassan had no salary

INSERT INTO employee_skill (employment_id, skill) VALUES
    ('EMP001','Databases'),
    ('EMP001','Algorithms'),
    ('EMP002','Databases'),
    ('EMP002','Programming'),
    ('EMP003','Operating Systems'),
    ('EMP004','Programming'),
    ('EMP005','Discrete Mathematics'),
    ('EMP006','Discrete Mathematics');

-- =====================================================================
--  3. COURSES, LAYOUT VERSIONS, INSTANCES  (2 original + 3 added courses)
-- =====================================================================
INSERT INTO course (course_code) VALUES
    ('IV1351'), ('IX1500'), ('ID1354'), ('DD1337'), ('SF1624');

INSERT INTO course_layout (course_code, course_name, min_students, max_students, hp, valid_from) VALUES
    ('IV1351','Data Storage Paradigms', 50, 250,  7.5, DATE '2025-01-01'),
    ('IV1351','Data Storage Paradigms', 50, 250, 15.0, DATE '2026-01-01'),   -- HG versioning
    ('IX1500','Discrete Mathematics',   50, 150,  7.5, DATE '2025-01-01'),
    ('ID1354','Software Development',    40, 250,  7.5, DATE '2025-01-01'),
    ('DD1337','Programming',            40, 300,  7.5, DATE '2025-01-01'),
    ('SF1624','Algebra and Geometry',   40, 250,  7.5, DATE '2025-01-01');

INSERT INTO course_instance (instance_id, course_layout_id, num_students, study_period, study_year) VALUES
    ('2025-50273',(SELECT course_layout_id FROM course_layout WHERE course_code='IV1351' AND valid_from=DATE '2025-01-01'),200,'P2',2025),
    ('2025-50413',(SELECT course_layout_id FROM course_layout WHERE course_code='IX1500' AND valid_from=DATE '2025-01-01'),150,'P1',2025),
    ('2026-60001',(SELECT course_layout_id FROM course_layout WHERE course_code='IV1351' AND valid_from=DATE '2026-01-01'),200,'P2',2026),
    ('2025-50600',(SELECT course_layout_id FROM course_layout WHERE course_code='ID1354' AND valid_from=DATE '2025-01-01'),120,'P1',2025),
    ('2025-50601',(SELECT course_layout_id FROM course_layout WHERE course_code='DD1337' AND valid_from=DATE '2025-01-01'),250,'P1',2025),
    ('2025-50602',(SELECT course_layout_id FROM course_layout WHERE course_code='SF1624' AND valid_from=DATE '2025-01-01'),180,'P3',2025),
    ('2025-50603',(SELECT course_layout_id FROM course_layout WHERE course_code='ID1354' AND valid_from=DATE '2025-01-01'), 90,'P4',2025),
    -- TASK 3, part 3: more P1 2025 instances, for the max-4-instances demo
    ('2025-50604',(SELECT course_layout_id FROM course_layout WHERE course_code='SF1624' AND valid_from=DATE '2025-01-01'),100,'P1',2025),
    ('2025-50605',(SELECT course_layout_id FROM course_layout WHERE course_code='IV1351' AND valid_from=DATE '2025-01-01'),150,'P1',2025),
    ('2025-50606',(SELECT course_layout_id FROM course_layout WHERE course_code='DD1337' AND valid_from=DATE '2025-01-01'),120,'P1',2025);

-- =====================================================================
--  4. PLANNED ACTIVITIES  (the five directly-planned activity types)
-- =====================================================================
INSERT INTO planned_activity (instance_id, activity_name, planned_hours) VALUES
    ('2025-50273','Lecture',20),('2025-50273','Tutorial',80),('2025-50273','Lab',40),('2025-50273','Seminar',80),('2025-50273','Others',650),
    ('2025-50413','Lecture',44),('2025-50413','Seminar',64),('2025-50413','Others',200),
    ('2026-60001','Lecture',24),('2026-60001','Lab',48),
    ('2025-50600','Lecture',30),('2025-50600','Lab',24),('2025-50600','Others',300),
    ('2025-50601','Lecture',40),('2025-50601','Tutorial',20),('2025-50601','Lab',48),('2025-50601','Others',400),
    ('2025-50602','Lecture',44),('2025-50602','Tutorial',60),('2025-50602','Others',250),
    ('2025-50603','Lecture',20),('2025-50603','Seminar',30),('2025-50603','Others',200),
    -- TASK 3, part 3
    ('2025-50604','Lecture',30),('2025-50604','Tutorial',40),('2025-50604','Others',150),
    ('2025-50605','Lecture',20),('2025-50605','Lab',40),('2025-50605','Seminar',40),('2025-50605','Others',300),
    ('2025-50606','Lecture',36),('2025-50606','Lab',40),('2025-50606','Others',200);

-- =====================================================================
--  5. EXAMINATION & ADMINISTRATION hours - TASK 3: nothing to insert here.
--     The trigger create_exam_admin_hours (triggers.sql) already
--     created one Examination and one Administration row for every course
--     instance inserted in section 3, from its #students and HP. The
--     allocations below depend on these rows, so if the triggers are
--     missing, this script fails instead of loading incomplete data.
-- =====================================================================

-- =====================================================================
--  6. ALLOCATIONS  (teacher -> activity of an instance, with hours).
--     Spread so one teacher (Cecilia, EMP003) spans several current-year
--     instances/periods, and some periods have a teacher in >1 instance.
-- =====================================================================
INSERT INTO employee_activity_allocation (employment_id, instance_id, activity_name, allocated_hours) VALUES
    -- IV1351 2025-50273 (P2): directly-planned activities
    ('EMP002','2025-50273','Lecture',20),('EMP002','2025-50273','Seminar',80),
    ('EMP003','2025-50273','Lab',40),('EMP004','2025-50273','Tutorial',80),
    -- IV1351 2025-50273: exam/admin (exam 90+87=177, admin 83)
    ('EMP002','2025-50273','Examination',90),('EMP003','2025-50273','Examination',87),('EMP002','2025-50273','Administration',83),
    -- IX1500 2025-50413 (P1)
    ('EMP006','2025-50413','Lecture',44),('EMP005','2025-50413','Seminar',64),
    ('EMP006','2025-50413','Examination',141),('EMP005','2025-50413','Administration',73),
    -- IV1351 2026-60001 (P2 2026)
    ('EMP002','2026-60001','Lecture',24),('EMP003','2026-60001','Lab',48),
    ('EMP002','2026-60001','Examination',177),('EMP003','2026-60001','Administration',98),
    -- ID1354 2025-50600 (P1): Cecilia + David
    ('EMP003','2025-50600','Lecture',30),('EMP003','2025-50600','Others',150),('EMP003','2025-50600','Examination',119),('EMP003','2025-50600','Administration',67),
    ('EMP004','2025-50600','Lab',24),('EMP004','2025-50600','Others',150),
    -- DD1337 2025-50601 (P1): Gita + David + Fredrik
    ('EMP007','2025-50601','Lecture',40),('EMP007','2025-50601','Others',200),('EMP007','2025-50601','Examination',213),('EMP007','2025-50601','Administration',93),
    ('EMP004','2025-50601','Lab',48),('EMP004','2025-50601','Others',100),
    ('EMP006','2025-50601','Tutorial',20),('EMP006','2025-50601','Others',100),
    -- SF1624 2025-50602 (P3): Cecilia + Hassan
    ('EMP003','2025-50602','Lecture',44),('EMP003','2025-50602','Others',125),('EMP003','2025-50602','Examination',163),
    ('EMP008','2025-50602','Tutorial',60),('EMP008','2025-50602','Others',125),('EMP008','2025-50602','Administration',79),
    -- ID1354 2025-50603 (P4): Cecilia + Gita
    ('EMP003','2025-50603','Lecture',20),('EMP003','2025-50603','Others',100),('EMP003','2025-50603','Examination',97),('EMP003','2025-50603','Administration',61),
    ('EMP007','2025-50603','Seminar',30),('EMP007','2025-50603','Others',100),
    -- TASK 3, part 3 (all P1 2025). Fredrik (EMP006) gets his 3rd P1 instance here.
    -- SF1624 2025-50604: Fredrik + Hassan (exam 105, admin 63)
    ('EMP006','2025-50604','Lecture',30),
    ('EMP008','2025-50604','Tutorial',40),('EMP008','2025-50604','Others',150),('EMP008','2025-50604','Examination',105),('EMP008','2025-50604','Administration',63),
    -- IV1351 2025-50605: Cecilia + David; Lecture left for the demo (exam 141, admin 73)
    ('EMP003','2025-50605','Seminar',40),('EMP003','2025-50605','Others',300),('EMP003','2025-50605','Examination',141),('EMP003','2025-50605','Administration',73),
    ('EMP004','2025-50605','Lab',40),
    -- DD1337 2025-50606: Gita; Lecture left for the demo (exam 119, admin 67)
    ('EMP007','2025-50606','Lab',40),('EMP007','2025-50606','Others',200),('EMP007','2025-50606','Examination',119),('EMP007','2025-50606','Administration',67);

COMMIT;

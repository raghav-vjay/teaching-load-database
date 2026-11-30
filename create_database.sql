-- =====================================================================
--  IV1351 HT26 - Project Task 1
--  Course Layout and Teaching Load Allocations
--  PostgreSQL schema creation script  (create.sql)
--
--  Conventions
--    * Natural keys used as PK where a single stable identifier exists;
--      surrogate PK only where the natural key is composite AND the table
--      is referenced by children (course_layout, address).
--    * Foreign keys match their referenced PK type exactly.
--    * NOT NULL everywhere unless explicitly optional (only supervisor_id).
--  Referential actions
--    * ON UPDATE CASCADE on every FK (natural-key renames propagate).
--    * ON DELETE: CASCADE for owned/weak detail, RESTRICT for shared
--      parents, SET NULL for the optional supervisor link.
--  Higher grade
--    * course layout is versioned (course -> many course_layout versions).
--    * salary is dated history.
--    * the "max 4 instances per period" limit is stored in `constants`
--      and enforced by a trigger (see end of file).
-- =====================================================================

-- Drop in reverse dependency order so the script is re-runnable.
DROP TABLE IF EXISTS employee_activity_allocation CASCADE;
DROP TABLE IF EXISTS employee_skill               CASCADE;
DROP TABLE IF EXISTS salary                        CASCADE;
DROP TABLE IF EXISTS planned_activity             CASCADE;
DROP TABLE IF EXISTS course_instance              CASCADE;
DROP TABLE IF EXISTS course_layout                CASCADE;
DROP TABLE IF EXISTS employee                      CASCADE;
DROP TABLE IF EXISTS department                    CASCADE;
DROP TABLE IF EXISTS person                        CASCADE;
DROP TABLE IF EXISTS address                       CASCADE;
DROP TABLE IF EXISTS job_title                     CASCADE;
DROP TABLE IF EXISTS teaching_activity            CASCADE;
DROP TABLE IF EXISTS course                        CASCADE;
DROP TABLE IF EXISTS constants                     CASCADE;

-- =====================================================================
--  1. Independent tables (no outgoing foreign keys)
-- =====================================================================

-- Stored system constants, e.g. the "max 4 instances per period" limit.
-- Keeping the value here (HG 2) means no application has to hardcode it.
CREATE TABLE constants (
    name   VARCHAR(100)  NOT NULL,
    value  INT           NOT NULL,
    CONSTRAINT pk_constants   PRIMARY KEY (name),
    CONSTRAINT ck_constants_value CHECK (value >= 0)
);

-- The stable identity of a course (its code). Versioned details live in
-- course_layout, so this table holds only the code.
CREATE TABLE course (
    course_code  CHAR(6)  NOT NULL,
    CONSTRAINT pk_course  PRIMARY KEY (course_code)
);

-- The catalogue of teaching-activity types and their preparation factor.
CREATE TABLE teaching_activity (
    activity_name  VARCHAR(50)   NOT NULL,
    factor         DECIMAL(3,1)  NOT NULL,
    CONSTRAINT pk_teaching_activity  PRIMARY KEY (activity_name),
    CONSTRAINT ck_activity_factor    CHECK (factor >= 1)
);

-- The catalogue of job titles / designations.
CREATE TABLE job_title (
    job_title  VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_job_title  PRIMARY KEY (job_title)
);

-- A physical address, shared by everyone who lives there. Surrogate PK
-- because its natural identity is composite and persons reference it.
CREATE TABLE address (
    address_id  INT GENERATED ALWAYS AS IDENTITY,
    street      VARCHAR(100)  NOT NULL,
    zip_code    CHAR(5)       NOT NULL,
    city        VARCHAR(30)   NOT NULL,
    CONSTRAINT pk_address  PRIMARY KEY (address_id)
);

-- =====================================================================
--  2. Course layout (versioned) and instances
-- =====================================================================

-- A dated version of a course's definition. A new row is added whenever
-- something changes, so every instance can resolve the values that
-- applied in its own period. Surrogate PK keeps the instance FK one column.
CREATE TABLE course_layout (
    course_layout_id  SMALLINT GENERATED ALWAYS AS IDENTITY,
    course_code       CHAR(6)       NOT NULL,
    course_name       VARCHAR(100)  NOT NULL,
    min_students      SMALLINT      NOT NULL,
    max_students      SMALLINT      NOT NULL,
    hp                DECIMAL(4,1)  NOT NULL,
    valid_from        DATE          NOT NULL,
    CONSTRAINT pk_course_layout          PRIMARY KEY (course_layout_id),
    CONSTRAINT uq_course_layout_version  UNIQUE (course_code, valid_from),
    CONSTRAINT fk_course_layout_course   FOREIGN KEY (course_code)
                                         REFERENCES course (course_code)
                                         ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_layout_hp              CHECK (hp > 0),
    CONSTRAINT ck_layout_min             CHECK (min_students >= 0),
    CONSTRAINT ck_layout_minmax          CHECK (max_students >= min_students)
);

-- One actual offering of a layout version, in a period of a year.
CREATE TABLE course_instance (
    instance_id       CHAR(10)   NOT NULL,
    course_layout_id  SMALLINT   NOT NULL,
    num_students      SMALLINT   NOT NULL,
    study_period      CHAR(2)    NOT NULL,
    study_year        SMALLINT   NOT NULL,
    CONSTRAINT pk_course_instance        PRIMARY KEY (instance_id),
    CONSTRAINT fk_instance_layout        FOREIGN KEY (course_layout_id)
                                         REFERENCES course_layout (course_layout_id)
                                         ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_instance_students      CHECK (num_students >= 0),
    CONSTRAINT ck_instance_period        CHECK (study_period IN ('P1','P2','P3','P4')),
    CONSTRAINT ck_instance_year          CHECK (study_year > 0)
);

-- The planned hours for one activity type within one instance (weak:
-- PK is both parent keys). Identifying relationships to both parents.
CREATE TABLE planned_activity (
    instance_id    CHAR(10)     NOT NULL,
    activity_name  VARCHAR(50)  NOT NULL,
    planned_hours  SMALLINT     NOT NULL,
    CONSTRAINT pk_planned_activity       PRIMARY KEY (instance_id, activity_name),
    CONSTRAINT fk_planned_instance       FOREIGN KEY (instance_id)
                                         REFERENCES course_instance (instance_id)
                                         ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_planned_activity_type  FOREIGN KEY (activity_name)
                                         REFERENCES teaching_activity (activity_name)
                                         ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_planned_hours          CHECK (planned_hours >= 0)
);

-- =====================================================================
--  3. People, departments, employment
-- =====================================================================

-- A human's identity and contact details. Address is referenced, not stored.
CREATE TABLE person (
    personal_number  CHAR(12)     NOT NULL,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    phone_number     VARCHAR(15)  NOT NULL,
    address_id       INT          NOT NULL,
    CONSTRAINT pk_person          PRIMARY KEY (personal_number),
    CONSTRAINT fk_person_address  FOREIGN KEY (address_id)
                                  REFERENCES address (address_id)
                                  ON UPDATE CASCADE ON DELETE RESTRICT
);

-- A department. manager_id references an employee; because department and
-- employee reference each other, that FK is added by ALTER below (after
-- employee exists) and is DEFERRABLE so both can be inserted together.
CREATE TABLE department (
    department_name  VARCHAR(100)  NOT NULL,
    manager_id       VARCHAR(10)   NOT NULL,
    CONSTRAINT pk_department         PRIMARY KEY (department_name),
    CONSTRAINT uq_department_manager UNIQUE (manager_id)
);

-- The employment facts of a person (the teacher role). "is a" person via
-- personal_number (UNIQUE => 1:1). supervisor_id is a self-reference.
CREATE TABLE employee (
    employment_id    VARCHAR(10)   NOT NULL,
    personal_number  CHAR(12)      NOT NULL,
    department_name  VARCHAR(100)  NOT NULL,
    job_title        VARCHAR(30)   NOT NULL,
    supervisor_id    VARCHAR(10),                       -- nullable: top of chain
    CONSTRAINT pk_employee              PRIMARY KEY (employment_id),
    CONSTRAINT uq_employee_person       UNIQUE (personal_number),      -- 1:1 is-a
    CONSTRAINT fk_employee_person       FOREIGN KEY (personal_number)
                                        REFERENCES person (personal_number)
                                        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_employee_department   FOREIGN KEY (department_name)
                                        REFERENCES department (department_name)
                                        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_employee_job_title    FOREIGN KEY (job_title)
                                        REFERENCES job_title (job_title)
                                        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_employee_supervisor   FOREIGN KEY (supervisor_id)
                                        REFERENCES employee (employment_id)
                                        ON UPDATE CASCADE ON DELETE SET NULL
);

-- Close the circular department<->employee reference now that both exist.
-- DEFERRABLE INITIALLY DEFERRED: the FK is checked at COMMIT, so a
-- department and its manager-employee can be inserted in one transaction.
ALTER TABLE department
    ADD CONSTRAINT fk_department_manager
        FOREIGN KEY (manager_id) REFERENCES employee (employment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
        DEFERRABLE INITIALLY DEFERRED;

-- Dated salary history for an employee (weak). Needed to compute teaching
-- cost for any past period.
CREATE TABLE salary (
    valid_from     DATE          NOT NULL,
    employment_id  VARCHAR(10)   NOT NULL,
    amount         DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_salary           PRIMARY KEY (employment_id, valid_from),
    CONSTRAINT fk_salary_employee  FOREIGN KEY (employment_id)
                                   REFERENCES employee (employment_id)
                                   ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_salary_amount    CHECK (amount >= 0)
);

-- The skills attached to an employee (multivalued attribute as a table).
CREATE TABLE employee_skill (
    skill          VARCHAR(100)  NOT NULL,
    employment_id  VARCHAR(10)   NOT NULL,
    CONSTRAINT pk_employee_skill       PRIMARY KEY (employment_id, skill),
    CONSTRAINT fk_empskill_employee    FOREIGN KEY (employment_id)
                                       REFERENCES employee (employment_id)
                                       ON UPDATE CASCADE ON DELETE CASCADE
);

-- =====================================================================
--  4. Teaching-load allocation (the M:N teacher <-> planned_activity)
-- =====================================================================

-- Which teacher is allocated to which planned activity, and for how many
-- hours. (instance_id, activity_name) together reference planned_activity.
CREATE TABLE employee_activity_allocation (
    employment_id    VARCHAR(10)   NOT NULL,
    instance_id      CHAR(10)      NOT NULL,
    activity_name    VARCHAR(50)   NOT NULL,
    allocated_hours  SMALLINT      NOT NULL,
    CONSTRAINT pk_allocation             PRIMARY KEY (employment_id, instance_id, activity_name),
    CONSTRAINT fk_alloc_employee         FOREIGN KEY (employment_id)
                                         REFERENCES employee (employment_id)
                                         ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_alloc_planned_activity FOREIGN KEY (instance_id, activity_name)
                                         REFERENCES planned_activity (instance_id, activity_name)
                                         ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_allocated_hours        CHECK (allocated_hours >= 0)
);

-- =====================================================================
--  5. Trigger: enforce "max N course instances per teacher per period"
--     The limit N is read from constants, not hardcoded (HG 2).
-- =====================================================================
CREATE OR REPLACE FUNCTION trg_check_max_instances_per_period()
RETURNS TRIGGER AS $$
DECLARE
    v_max     INT;
    v_period  CHAR(2);
    v_year    SMALLINT;
    v_count   INT;
BEGIN
    -- the configured limit; if none is set, impose no restriction
    SELECT value INTO v_max
      FROM constants
     WHERE name = 'max_instances_per_period';
    IF v_max IS NULL THEN
        RETURN NEW;
    END IF;

    -- the period and year of the instance in the new allocation
    SELECT study_period, study_year INTO v_period, v_year
      FROM course_instance
     WHERE instance_id = NEW.instance_id;

    -- distinct instances this teacher will be allocated to in that period,
    -- counting the new instance once (multiple activities of the same
    -- instance count as ONE instance)
    SELECT COUNT(DISTINCT ci.instance_id) INTO v_count
      FROM course_instance ci
     WHERE ci.study_period = v_period
       AND ci.study_year   = v_year
       AND ci.instance_id IN (
             SELECT NEW.instance_id
             UNION
             SELECT eaa.instance_id
               FROM employee_activity_allocation eaa
              WHERE eaa.employment_id = NEW.employment_id
       );

    IF v_count > v_max THEN
        RAISE EXCEPTION
          'Allocation rejected: teacher % would be allocated to % course instances in period %/% (maximum is %).',
          NEW.employment_id, v_count, v_period, v_year, v_max;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_max_instances_per_period
    BEFORE INSERT OR UPDATE ON employee_activity_allocation
    FOR EACH ROW
    EXECUTE FUNCTION trg_check_max_instances_per_period();

-- =====================================================================
--  IV1351 HT26 - Project Task 3: database-level rules
--
--  Run after create_database.sql and BEFORE insert_data.sql: the
--  insert script relies on the triggers to create the examination and
--  administration hours. The script can be run again: it replaces the
--  triggers.
--
--  1. check_max_students
--     A course instance may not have more registered students than its
--     course layout allows (course_layout.max_students). A CHECK constraint
--     cannot look in another table, so a trigger does it.
--
--  2. create_exam_admin_hours and recalculate_exam_admin_hours
--     Examination and administration hours depend on the number of students:
--         Examination    = 32 + 0.725 * #students
--         Administration = 2 * HP + 28 + 0.2 * #students     (rounded)
--     They are stored as planned_activity rows, so that they can be
--     allocated to teachers. To make sure they are never out of date, they
--     are never inserted by hand: the database creates them when a course
--     instance is inserted, and recalculates them in the SAME transaction
--     whenever its number of students (or its layout version) changes.
--     The planned cost then changes automatically. Allocations are not
--     touched, so the actual cost stays the same until hours are allocated.
-- =====================================================================

-- ---------------------------------------------------------------------
--  1. Enforce max_students
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_check_max_students()
RETURNS TRIGGER AS $$
DECLARE
    v_max SMALLINT;
BEGIN
    SELECT max_students INTO v_max
      FROM course_layout
     WHERE course_layout_id = NEW.course_layout_id;

    IF NEW.num_students > v_max THEN
        RAISE EXCEPTION
          'Course instance % would have % students, but its course layout allows at most %.',
          NEW.instance_id, NEW.num_students, v_max
          USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS check_max_students ON course_instance;
CREATE TRIGGER check_max_students
    BEFORE INSERT OR UPDATE OF num_students, course_layout_id ON course_instance
    FOR EACH ROW
    EXECUTE FUNCTION trg_check_max_students();

-- ---------------------------------------------------------------------
--  2. Create and recalculate the planned examination and administration
--     hours. One function, used by two triggers (on insert and on update),
--     so the formulas are written in one place only.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_recalculate_exam_admin_hours()
RETURNS TRIGGER AS $$
DECLARE
    v_hp DECIMAL(4,1);
BEGIN
    SELECT hp INTO v_hp
      FROM course_layout
     WHERE course_layout_id = NEW.course_layout_id;

    -- Create the two rows, or update them if the instance already has them.
    INSERT INTO planned_activity (instance_id, activity_name, planned_hours)
    VALUES (NEW.instance_id, 'Examination',    ROUND(32 + 0.725 * NEW.num_students)),
           (NEW.instance_id, 'Administration', ROUND(2 * v_hp + 28 + 0.2 * NEW.num_students))
    ON CONFLICT (instance_id, activity_name)
    DO UPDATE SET planned_hours = EXCLUDED.planned_hours;

    RETURN NULL;   -- the return value of an AFTER trigger is ignored
END;
$$ LANGUAGE plpgsql;

-- When a course instance is created
DROP TRIGGER IF EXISTS create_exam_admin_hours ON course_instance;
CREATE TRIGGER create_exam_admin_hours
    AFTER INSERT ON course_instance
    FOR EACH ROW
    EXECUTE FUNCTION trg_recalculate_exam_admin_hours();

-- When the number of students (or the layout version) of an instance changes
DROP TRIGGER IF EXISTS recalculate_exam_admin_hours ON course_instance;
CREATE TRIGGER recalculate_exam_admin_hours
    AFTER UPDATE OF num_students, course_layout_id ON course_instance
    FOR EACH ROW
    WHEN (OLD.num_students     IS DISTINCT FROM NEW.num_students
       OR OLD.course_layout_id IS DISTINCT FROM NEW.course_layout_id)
    EXECUTE FUNCTION trg_recalculate_exam_admin_hours();

package se.kth.iv1351.teachalloc.integration;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import se.kth.iv1351.teachalloc.model.Allocation;
import se.kth.iv1351.teachalloc.model.CourseInstance;
import se.kth.iv1351.teachalloc.model.PlannedActivity;
import se.kth.iv1351.teachalloc.model.Teacher;
import se.kth.iv1351.teachalloc.model.TeachingCostInputs;

/**
 * This data access object (DAO) encapsulates all database calls in the
 * teaching allocation program. No code outside this class shall have any
 * knowledge about the database.
 *
 * The DAO only creates, reads, updates and deletes rows. It contains no
 * business logic: all decisions are made by the controller and the model.
 *
 * Transactions: autocommit is turned off. A method ends its transaction with
 * commit() when it succeeded and rollback() when it failed, except the methods
 * that lock rows: they leave the transaction open, so that the caller can read
 * and change the locked data before anyone else can. Transactions use
 * PostgreSQL's default isolation level READ COMMITTED, except
 * findTeachingCostInputs, which reads all its data in one REPEATABLE READ
 * transaction.
 */
public class TeachingDAO {
    // Connection details. Each one can be overridden with an environment
    // variable, so a real password never has to be written in the code.
    private static final String DEFAULT_URL = "jdbc:postgresql://localhost:5432/IV1351";
    private static final String DEFAULT_USER = "postgres";
    private static final String DEFAULT_PASSWORD = "postgres";

    private Connection connection;
    private PreparedStatement startRepeatableReadStmt;
    private PreparedStatement findConstantStmt;
    private PreparedStatement findCourseInstanceStmt;
    private PreparedStatement findCourseInstanceLockingStmt;
    private PreparedStatement updateNumStudentsStmt;
    private PreparedStatement findPlannedActivitiesStmt;
    private PreparedStatement findAllocationsStmt;
    private PreparedStatement findLatestSalariesStmt;
    private PreparedStatement findTeacherStmt;
    private PreparedStatement findTeacherLockingStmt;
    private PreparedStatement findTeacherInstancesInPeriodStmt;
    private PreparedStatement createAllocationStmt;
    private PreparedStatement deleteAllocationStmt;
    private PreparedStatement createTeachingActivityStmt;
    private PreparedStatement createPlannedActivityStmt;
    
    /**
     * Constructs a new DAO object connected to the teaching allocation database.
     *
     * @throws TeachingDBException If unable to connect.
     */
    public TeachingDAO() throws TeachingDBException {
        try {
            connectToDB();
            prepareStatements();
        } catch (SQLException exception) {
            throw new TeachingDBException("Could not connect to datasource.", exception);
        }
    }

    /**
     * Reads the value of a constant stored in the constants table, for
     * example "current_year" or "monthly_hours".
     *
     * @param name The name of the constant.
     * @return The value of the constant.
     * @throws TeachingDBException If the constant does not exist, or the read failed.
     */
    public int findConstant(String name) throws TeachingDBException {
        String failureMsg = "Could not read the constant " + name + ".";
        try {
            findConstantStmt.setString(1, name);
            try (ResultSet result = findConstantStmt.executeQuery()) {
                if (!result.next()) {
                    throw handleException(failureMsg + " It does not exist.", null);
                }
                int value = result.getInt("value");
                connection.commit();
                return value;
            }
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Searches for the course instance with the specified id.
     *
     * @param instanceId    The id of the course instance, e.g. 2025-50413.
     * @param lockExclusive If <code>true</code>, the instance's row is locked
     *                      (SELECT ... FOR NO KEY UPDATE) and the transaction is
     *                      NOT ended, so that the caller can update the instance
     *                      before anyone else can change it. If <code>false</code>,
     *                      nothing is locked and the transaction is committed.
     * @return The course instance, or <code>null</code> if there is no such instance.
     * @throws TeachingDBException If the search failed.
     */
    public CourseInstance findCourseInstance(String instanceId, boolean lockExclusive)
            throws TeachingDBException {
        String failureMsg = "Could not search for course instance " + instanceId + ".";
        try {
            CourseInstance instance = readCourseInstance(
                    lockExclusive ? findCourseInstanceLockingStmt : findCourseInstanceStmt, instanceId);
            if (!lockExclusive || instance == null) {
                connection.commit();   // nothing locked, so end the transaction now
            }
            return instance;
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Stores the instance's number of students, and commits. In the database,
     * the trigger recalculate_exam_admin_hours then updates the planned
     * examination and administration hours, and the trigger check_max_students
     * rejects the change if the course layout's max_students is exceeded. If
     * anything fails, the whole transaction is rolled back.
     *
     * @param instance The instance, with the new number of students.
     * @throws TeachingDBException If the update failed or was rejected.
     */
    public void updateNumStudents(CourseInstance instance) throws TeachingDBException {
        String failureMsg = "Could not update the number of students of "
                + instance.instanceId() + ".";
        try {
            updateNumStudentsStmt.setInt(1, instance.numStudents());
            updateNumStudentsStmt.setString(2, instance.instanceId());
            int updatedRows = updateNumStudentsStmt.executeUpdate();
            if (updatedRows != 1) {
                throw handleException(failureMsg + " No such instance.", null);
            }
            connection.commit();
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Retrieves everything needed to calculate the teaching cost of a course
     * instance: the instance, its planned activities, its allocations (each
     * with the teacher's most recent monthly salary), and the most recent
     * monthly salary of every employee.
     *
     * All of it is read in ONE transaction with isolation level REPEATABLE
     * READ, so every read sees the database as it was at the same moment. A
     * change committed by someone else in the middle cannot make the values
     * come from different states. The isolation level applies to this
     * transaction only; it is committed at the end.
     *
     * @param instanceId The id of the course instance.
     * @return The data. Its instance is <code>null</code> if there is no such instance.
     * @throws TeachingDBException If the read failed.
     */
    public TeachingCostInputs findTeachingCostInputs(String instanceId) throws TeachingDBException {
        String failureMsg = "Could not read the data for the teaching cost of " + instanceId + ".";
        try {
            startRepeatableReadStmt.execute();
            TeachingCostInputs inputs = new TeachingCostInputs(
                    readCourseInstance(findCourseInstanceStmt, instanceId),
                    readPlannedActivities(instanceId),
                    readAllocations(instanceId),
                    readLatestMonthlySalaries());
            connection.commit();
            return inputs;
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Searches for the teacher with the specified employment id.
     *
     * @param employmentId  The teacher, e.g. EMP006.
     * @param lockExclusive If <code>true</code>, the teacher's row is locked
     *                      (SELECT ... FOR UPDATE) and the transaction is NOT
     *                      ended. The lock is used for all of the teacher's
     *                      allocations: while it is held, no one else can
     *                      allocate to the teacher. If <code>false</code>,
     *                      nothing is locked and the transaction is committed.
     * @return The teacher, or <code>null</code> if there is no such teacher.
     * @throws TeachingDBException If the search failed.
     */
    public Teacher findTeacher(String employmentId, boolean lockExclusive) throws TeachingDBException {
        String failureMsg = "Could not search for teacher " + employmentId + ".";
        PreparedStatement stmt = lockExclusive ? findTeacherLockingStmt : findTeacherStmt;
        try {
            stmt.setString(1, employmentId);
            Teacher teacher = null;
            try (ResultSet result = stmt.executeQuery()) {
                if (result.next()) {
                    teacher = new Teacher(result.getString("employment_id"),
                            result.getString("first_name"),
                            result.getString("last_name"));
                }
            }
            if (!lockExclusive || teacher == null) {
                connection.commit();   // nothing locked, so end the transaction now
            }
            return teacher;
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Retrieves the course instances the teacher is allocated to in the
     * specified period. Does NOT end the transaction: it is meant to be called
     * while the teacher is locked by {@link #findTeacher}.
     *
     * @param employmentId The teacher.
     * @param studyPeriod  The period, P1-P4.
     * @param studyYear    The year.
     * @return The ids of the instances, each listed once.
     * @throws TeachingDBException If the read failed.
     */
    public List<String> findTeacherInstancesInPeriod(String employmentId, String studyPeriod,
                                                     int studyYear) throws TeachingDBException {
        String failureMsg = "Could not read the course instances of " + employmentId + ".";
        List<String> instanceIds = new ArrayList<>();
        try {
            findTeacherInstancesInPeriodStmt.setString(1, employmentId);
            findTeacherInstancesInPeriodStmt.setString(2, studyPeriod);
            findTeacherInstancesInPeriodStmt.setInt(3, studyYear);
            try (ResultSet result = findTeacherInstancesInPeriodStmt.executeQuery()) {
                while (result.next()) {
                    instanceIds.add(result.getString("instance_id"));
                }
            }
            return instanceIds;
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }
        /**
     * Creates a new teaching activity type. Does NOT end the transaction, so it
     * can be combined with {@link #createPlannedActivity} into one atomic
     * operation; that method ends the transaction.
     *
     * @param activityName The name of the new activity, e.g. Exercise.
     * @param factor       The preparation factor (work hours per scheduled hour).
     * @throws TeachingDBException If the activity could not be created.
     */
    public void createTeachingActivity(String activityName, double factor) throws TeachingDBException {
        String failureMsg = "Could not create the teaching activity " + activityName + ".";
        try {
            createTeachingActivityStmt.setString(1, activityName);
            createTeachingActivityStmt.setDouble(2, factor);
            createTeachingActivityStmt.executeUpdate();
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Plans a number of hours of an activity in a course instance, and commits.
     * This also ends a transaction started by {@link #createTeachingActivity};
     * if the insert fails, the whole transaction is rolled back.
     *
     * @param instanceId   The course instance the activity is planned in.
     * @param activityName The activity, which must exist in teaching_activity.
     * @param plannedHours The planned hours, before the factor is applied.
     * @throws TeachingDBException If the planned activity could not be created.
     */
    public void createPlannedActivity(String instanceId, String activityName, int plannedHours)
            throws TeachingDBException {
        String failureMsg = "Could not plan " + activityName + " in " + instanceId + ".";
        try {
            createPlannedActivityStmt.setString(1, instanceId);
            createPlannedActivityStmt.setString(2, activityName);
            createPlannedActivityStmt.setInt(3, plannedHours);
            createPlannedActivityStmt.executeUpdate();
            connection.commit();
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }
    /**
     * Creates an allocation of hours of a planned activity to a teacher, and
     * commits. This also ends a transaction started by a locking find method.
     * If the insert fails, the transaction is rolled back.
     *
     * @param employmentId   The teacher.
     * @param instanceId     The course instance.
     * @param activityName   The activity, which must be planned for the instance.
     * @param allocatedHours The hours, before the factor is applied.
     * @throws TeachingDBException If the allocation failed.
     */
    public void createAllocation(String employmentId, String instanceId, String activityName,
                                 int allocatedHours) throws TeachingDBException {
        String failureMsg = "Could not allocate " + activityName + " in " + instanceId
                + " to " + employmentId + ".";
        try {
            createAllocationStmt.setString(1, employmentId);
            createAllocationStmt.setString(2, instanceId);
            createAllocationStmt.setString(3, activityName);
            createAllocationStmt.setInt(4, allocatedHours);
            createAllocationStmt.executeUpdate();
            connection.commit();
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Deletes a teacher's allocation of one activity in one course instance,
     * and commits.
     *
     * @param employmentId The teacher.
     * @param instanceId   The course instance.
     * @param activityName The activity.
     * @throws TeachingDBException If there is no such allocation, or the delete failed.
     */
    public void deleteAllocation(String employmentId, String instanceId, String activityName)
            throws TeachingDBException {
        String failureMsg = "Could not deallocate " + activityName + " in " + instanceId
                + " from " + employmentId + ".";
        try {
            deleteAllocationStmt.setString(1, employmentId);
            deleteAllocationStmt.setString(2, instanceId);
            deleteAllocationStmt.setString(3, activityName);
            int deletedRows = deleteAllocationStmt.executeUpdate();
            if (deletedRows != 1) {
                throw handleException(failureMsg + " There is no such allocation.", null);
            }
            connection.commit();
        } catch (SQLException sqle) {
            throw handleException(failureMsg, sqle);
        }
    }

    /**
     * Rolls back the ongoing transaction, which also releases its locks. Used
     * by the controller when an operation is rejected after rows were locked.
     *
     * @throws TeachingDBException If the rollback failed.
     */
    public void rollback() throws TeachingDBException {
        try {
            connection.rollback();
        } catch (SQLException sqle) {
            throw new TeachingDBException("Could not roll back the transaction.", sqle);
        }
    }

    // ---------------------------------------------------------------------
    //  Reads used inside a transaction. They do not commit; the public
    //  method that calls them ends the transaction.
    // ---------------------------------------------------------------------

    private CourseInstance readCourseInstance(PreparedStatement stmt, String instanceId)
            throws SQLException {
        stmt.setString(1, instanceId);
        try (ResultSet result = stmt.executeQuery()) {
            if (!result.next()) {
                return null;
            }
            return new CourseInstance(result.getString("instance_id"),
                    result.getString("course_code"),
                    result.getString("study_period"),
                    result.getInt("study_year"),
                    result.getInt("num_students"));
        }
    }

    private List<PlannedActivity> readPlannedActivities(String instanceId) throws SQLException {
        List<PlannedActivity> activities = new ArrayList<>();
        findPlannedActivitiesStmt.setString(1, instanceId);
        try (ResultSet result = findPlannedActivitiesStmt.executeQuery()) {
            while (result.next()) {
                activities.add(new PlannedActivity(result.getString("activity_name"),
                        result.getInt("planned_hours"),
                        result.getDouble("factor")));
            }
        }
        return activities;
    }

    private List<Allocation> readAllocations(String instanceId) throws SQLException {
        List<Allocation> allocations = new ArrayList<>();
        findAllocationsStmt.setString(1, instanceId);
        try (ResultSet result = findAllocationsStmt.executeQuery()) {
            while (result.next()) {
                double salary = result.getDouble("monthly_salary");
                Double monthlySalary = result.wasNull() ? null : salary;
                allocations.add(new Allocation(result.getString("employment_id"),
                        result.getString("activity_name"),
                        result.getInt("allocated_hours"),
                        result.getDouble("factor"),
                        monthlySalary));
            }
        }
        return allocations;
    }

    private List<Double> readLatestMonthlySalaries() throws SQLException {
        List<Double> salaries = new ArrayList<>();
        try (ResultSet result = findLatestSalariesStmt.executeQuery()) {
            while (result.next()) {
                salaries.add(result.getDouble("amount"));
            }
        }
        return salaries;
    }

    private void connectToDB() throws SQLException {
        String url = envOrDefault("DB_URL", DEFAULT_URL);
        String user = envOrDefault("DB_USER", DEFAULT_USER);
        String password = envOrDefault("DB_PASSWORD", DEFAULT_PASSWORD);
        connection = DriverManager.getConnection(url, user, password);
        // REQUIRED by Task 3: no autocommit, the program decides when to commit.
        connection.setAutoCommit(false);
    }

    private void prepareStatements() throws SQLException {
        // Must be the first statement of a transaction; applies to that transaction only.
        startRepeatableReadStmt = connection.prepareStatement(
                "SET TRANSACTION ISOLATION LEVEL REPEATABLE READ");

        findConstantStmt = connection.prepareStatement(
                "SELECT value FROM constants WHERE name = ?");

        String findCourseInstanceSql =
                "SELECT ci.instance_id, cl.course_code, ci.study_period, ci.study_year, ci.num_students"
                + " FROM course_instance ci"
                + " JOIN course_layout cl ON cl.course_layout_id = ci.course_layout_id"
                + " WHERE ci.instance_id = ?";
        findCourseInstanceStmt = connection.prepareStatement(findCourseInstanceSql);
        // Locks only the course_instance row (OF ci), not the layout. NO KEY:
        // we change num_students, never the primary key (same lock as the bank).
        findCourseInstanceLockingStmt = connection.prepareStatement(
                findCourseInstanceSql + " FOR NO KEY UPDATE OF ci");

        updateNumStudentsStmt = connection.prepareStatement(
                "UPDATE course_instance SET num_students = ? WHERE instance_id = ?");

        findPlannedActivitiesStmt = connection.prepareStatement(
                "SELECT pa.activity_name, pa.planned_hours, ta.factor"
                + " FROM planned_activity pa"
                + " JOIN teaching_activity ta ON ta.activity_name = pa.activity_name"
                + " WHERE pa.instance_id = ?");

        // LEFT JOIN: a teacher without a salary still shows up (with salary NULL),
        // so the model can report it instead of silently leaving the hours out.
        findAllocationsStmt = connection.prepareStatement(
                "SELECT eaa.employment_id, eaa.activity_name, eaa.allocated_hours, ta.factor,"
                + "       s.amount AS monthly_salary"
                + " FROM employee_activity_allocation eaa"
                + " JOIN teaching_activity ta ON ta.activity_name = eaa.activity_name"
                + " LEFT JOIN salary s ON s.employment_id = eaa.employment_id"
                + "  AND s.valid_from = (SELECT MAX(s2.valid_from) FROM salary s2"
                + "                      WHERE s2.employment_id = eaa.employment_id)"
                + " WHERE eaa.instance_id = ?");

        findLatestSalariesStmt = connection.prepareStatement(
                "SELECT s.amount FROM salary s"
                + " WHERE s.valid_from = (SELECT MAX(s2.valid_from) FROM salary s2"
                + "                       WHERE s2.employment_id = s.employment_id)");

        String findTeacherSql =
                "SELECT e.employment_id, p.first_name, p.last_name"
                + " FROM employee e"
                + " JOIN person p ON p.personal_number = e.personal_number"
                + " WHERE e.employment_id = ?";
        findTeacherStmt = connection.prepareStatement(findTeacherSql);
        // Locks only the employee row (OF e). The row is used as a lock for
        // all of the teacher's allocations; nothing in it is changed.
        findTeacherLockingStmt = connection.prepareStatement(findTeacherSql + " FOR UPDATE OF e");

        findTeacherInstancesInPeriodStmt = connection.prepareStatement(
                "SELECT DISTINCT ci.instance_id"
                + " FROM employee_activity_allocation eaa"
                + " JOIN course_instance ci ON ci.instance_id = eaa.instance_id"
                + " WHERE eaa.employment_id = ? AND ci.study_period = ? AND ci.study_year = ?"
                + " ORDER BY ci.instance_id");

        createAllocationStmt = connection.prepareStatement(
                "INSERT INTO employee_activity_allocation"
                + " (employment_id, instance_id, activity_name, allocated_hours) VALUES (?, ?, ?, ?)");

        deleteAllocationStmt = connection.prepareStatement(
                "DELETE FROM employee_activity_allocation"
                + " WHERE employment_id = ? AND instance_id = ? AND activity_name = ?");

        createTeachingActivityStmt = connection.prepareStatement(
                "INSERT INTO teaching_activity (activity_name, factor) VALUES (?, ?)");

        createPlannedActivityStmt = connection.prepareStatement(
                "INSERT INTO planned_activity (instance_id, activity_name, planned_hours) VALUES (?, ?, ?)");
    }

    /**
     * Rolls back the ongoing transaction and returns an exception describing
     * the failure, so that the caller can write: throw handleException(...).
     */
    private TeachingDBException handleException(String failureMsg, Exception cause) {
        String completeFailureMsg = failureMsg;
        try {
            connection.rollback();
        } catch (SQLException rollbackExc) {
            completeFailureMsg = completeFailureMsg
                    + " Also failed to rollback transaction because of: " + rollbackExc.getMessage();
        }
        if (cause != null) {
            return new TeachingDBException(completeFailureMsg, cause);
        }
        return new TeachingDBException(completeFailureMsg);
    }

    private static String envOrDefault(String variable, String defaultValue) {
        String value = System.getenv(variable);
        if (value == null || value.isBlank()) {
            return defaultValue;
        }
        return value;
    }
}

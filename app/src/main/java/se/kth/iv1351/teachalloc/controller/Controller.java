package se.kth.iv1351.teachalloc.controller;

import se.kth.iv1351.teachalloc.integration.TeachingDAO;
import se.kth.iv1351.teachalloc.integration.TeachingDBException;
import se.kth.iv1351.teachalloc.model.CourseInstance;
import se.kth.iv1351.teachalloc.model.RejectedException;
import se.kth.iv1351.teachalloc.model.Teacher;
import se.kth.iv1351.teachalloc.model.TeacherPeriodLoad;
import se.kth.iv1351.teachalloc.model.TeachingCost;
import se.kth.iv1351.teachalloc.model.TeachingCostDTO;
import se.kth.iv1351.teachalloc.model.TeachingCostInputs;
import se.kth.iv1351.teachalloc.model.TeachingException;

/**
 * This is the program's only controller, all calls to the model pass here.
 * The controller is also responsible for calling the DAO. Typically, the
 * controller first calls the DAO to retrieve data, then lets the model check
 * the rules and do the calculations, and finally tells the DAO to store the
 * changes (if any).
 *
 * Errors: database failures are wrapped in a TeachingException, so the view
 * never sees integration-layer classes. A RejectedException from the model,
 * meaning that a business rule does not allow the operation, is passed on.
 */
public class Controller {
    private static final String CURRENT_YEAR = "current_year";
    private static final String MONTHLY_HOURS = "monthly_hours";
    private static final String MAX_INSTANCES_PER_PERIOD = "max_instances_per_period";

    private final TeachingDAO teachingDb;

    /**
     * Creates a new instance, and retrieves a connection to the database.
     *
     * @throws TeachingDBException If unable to connect to the database.
     */
    public Controller() throws TeachingDBException {
        teachingDb = new TeachingDAO();
    }

    /**
     * @return The year that counts as the current year, read from the database.
     * @throws TeachingException If unable to read it.
     */
    public int getCurrentYear() throws TeachingException {
        try {
            return teachingDb.findConstant(CURRENT_YEAR);
        } catch (TeachingDBException tdbe) {
            throw new TeachingException("Could not read the current year.", tdbe);
        }
    }

    /**
     * Calculates the planned and the actual teaching cost of a course instance
     * given in the current year. The DAO reads all the numbers in one
     * transaction (one consistent snapshot), and the model (TeachingCost) does
     * the calculation.
     *
     * @param instanceId The id of the course instance.
     * @return The teaching cost.
     * @throws TeachingException If there is no such instance, or reading failed.
     * @throws RejectedException If the instance is not given in the current
     *                           year, or the cost cannot be calculated.
     */
    public TeachingCostDTO getTeachingCost(String instanceId)
            throws TeachingException, RejectedException {
        try {
            int currentYear = teachingDb.findConstant(CURRENT_YEAR);
            int monthlyHours = teachingDb.findConstant(MONTHLY_HOURS);
            TeachingCostInputs inputs = teachingDb.findTeachingCostInputs(instanceId);
            requireExisting(inputs.instance(), instanceId);
            return new TeachingCost(inputs, currentYear, monthlyHours);
        } catch (TeachingDBException tdbe) {
            throw new TeachingException("Could not calculate the teaching cost of "
                    + instanceId + ".", tdbe);
        }
    }

    /**
     * Adds (or, if negative, removes) registered students to a course instance,
     * in one transaction: the instance is found and locked, then updated and
     * committed. The database recalculates the planned examination and
     * administration hours, and rejects more students than max_students.
     *
     * @param instanceId The id of the course instance.
     * @param count      The number of students to add.
     * @return The instance with its new number of students.
     * @throws TeachingException If there is no such instance, or the change
     *                           failed or was rejected by the database. Nothing
     *                           is changed then.
     */
    public CourseInstance addStudents(String instanceId, int count) throws TeachingException {
        try {
            CourseInstance instance = findExistingCourseInstance(instanceId, true);
            CourseInstance changed = instance.withAddedStudents(count);
            teachingDb.updateNumStudents(changed);
            return changed;
        } catch (TeachingDBException tdbe) {
            throw new TeachingException("Could not change the number of students of "
                    + instanceId + ".", tdbe);
        }
    }

    /**
     * Allocates hours of a planned activity in a course instance to a teacher,
     * if the teacher does not then teach in more course instances in that
     * period than allowed. The check and the insert are one transaction:
     * <ol>
     * <li>find and lock the teacher (SELECT ... FOR UPDATE),</li>
     * <li>read the teacher's instances in the period,</li>
     * <li>let the model check the rule,</li>
     * <li>create the allocation and commit, or roll back if the rule is broken.</li>
     * </ol>
     *
     * @param employmentId   The teacher.
     * @param instanceId     The course instance.
     * @param activityName   The activity.
     * @param allocatedHours The hours, before the factor is applied.
     * @return The number of instances the teacher has in that period afterwards.
     * @throws TeachingException If the teacher or instance does not exist, or
     *                           the allocation failed. Nothing is changed then.
     * @throws RejectedException If the hours are not positive, or the teacher
     *                           would teach in too many instances. Nothing is
     *                           changed then.
     */
    public int allocate(String employmentId, String instanceId, String activityName,
                        int allocatedHours) throws TeachingException, RejectedException {
        String failureMsg = "Could not allocate " + activityName + " in " + instanceId
                + " to " + employmentId + ".";
        try {
            // Read what does not change during the allocation (each read commits).
            CourseInstance instance = findExistingCourseInstance(instanceId, false);
            int maxInstances = teachingDb.findConstant(MAX_INSTANCES_PER_PERIOD);

            Teacher teacher = teachingDb.findTeacher(employmentId, true);              // 1. lock
            if (teacher == null) {
                throw new TeachingException("There is no teacher " + employmentId + ".");
            }
            TeacherPeriodLoad load = new TeacherPeriodLoad(teacher,                      // 2. read
                    instance.studyPeriod(), instance.studyYear(),
                    teachingDb.findTeacherInstancesInPeriod(employmentId,
                            instance.studyPeriod(), instance.studyYear()),
                    maxInstances);
            load.checkAllocationAllowed(instanceId, allocatedHours);                     // 3. check
            teachingDb.createAllocation(employmentId, instanceId, activityName,         // 4. create
                    allocatedHours);
            return load.instanceCountWith(instanceId);
        } catch (TeachingDBException tdbe) {
            throw new TeachingException(failureMsg, tdbe);
        } catch (RejectedException rejected) {
            rollbackOngoingTransaction(failureMsg);   // releases the teacher's lock
            throw rejected;
        }
    }
        /**
     * Adds a new teaching activity and plans it in a course instance, in one
     * transaction: the activity type is created, then the hours are planned and
     * the transaction is committed. If either step fails, nothing is changed. A
     * teacher is allocated separately with {@link #allocate}, so that the
     * allocation still goes through the max-instances check.
     *
     * @param activityName The name of the new activity, e.g. Exercise.
     * @param factor       The preparation factor.
     * @param instanceId   The course instance to plan the activity in.
     * @param plannedHours The planned hours.
     * @throws TeachingException If the instance does not exist, or the activity
     *                           could not be added. Nothing is changed then.
     */
    public void addActivity(String activityName, double factor, String instanceId, int plannedHours)
            throws TeachingException {
        String failureMsg = "Could not add the activity " + activityName + ".";
        try {
            findExistingCourseInstance(instanceId, false); // clean message if no such instance
            teachingDb.createTeachingActivity(activityName, factor);
            teachingDb.createPlannedActivity(instanceId, activityName, plannedHours);
        } catch (TeachingDBException tdbe) {
            throw new TeachingException(failureMsg, tdbe);
        }
    }
    /**
     * Removes a teacher's allocation of one activity in one course instance.
     * Removing work can never break the max-instances rule, so no lock is needed.
     *
     * @param employmentId The teacher.
     * @param instanceId   The course instance.
     * @param activityName The activity.
     * @throws TeachingException If there is no such allocation, or it failed.
     */
    public void deallocate(String employmentId, String instanceId, String activityName)
            throws TeachingException {
        try {
            teachingDb.deleteAllocation(employmentId, instanceId, activityName);
        } catch (TeachingDBException tdbe) {
            throw new TeachingException("Could not deallocate " + activityName + " in "
                    + instanceId + " from " + employmentId + ".", tdbe);
        }
    }

    private CourseInstance findExistingCourseInstance(String instanceId, boolean lockExclusive)
            throws TeachingDBException, TeachingException {
        return requireExisting(teachingDb.findCourseInstance(instanceId, lockExclusive), instanceId);
    }

    private CourseInstance requireExisting(CourseInstance instance, String instanceId)
            throws TeachingException {
        if (instance == null) {
            throw new TeachingException("There is no course instance " + instanceId + ".");
        }
        return instance;
    }

    private void rollbackOngoingTransaction(String failureMsg) throws TeachingException {
        try {
            teachingDb.rollback();
        } catch (TeachingDBException tdbe) {
            throw new TeachingException(failureMsg, tdbe);
        }
    }
}

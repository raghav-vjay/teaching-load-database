package se.kth.iv1351.teachalloc.model;

import java.util.List;

/**
 * The course instances one teacher is allocated to in one study period, and
 * the rule that a teacher may not teach in more than a maximum number of
 * course instances in the same period (max_instances_per_period, 4).
 *
 * Several activities in the same instance count as ONE instance.
 */
public class TeacherPeriodLoad {
    private final Teacher teacher;
    private final String studyPeriod;
    private final int studyYear;
    private final List<String> instanceIds;
    private final int maxInstances;

    /**
     * @param teacher      The teacher.
     * @param studyPeriod  The period, P1-P4.
     * @param studyYear    The year.
     * @param instanceIds  The instances the teacher is allocated to in that period.
     * @param maxInstances The most instances a teacher may have in one period.
     */
    public TeacherPeriodLoad(Teacher teacher, String studyPeriod, int studyYear,
                             List<String> instanceIds, int maxInstances) {
        this.teacher = teacher;
        this.studyPeriod = studyPeriod;
        this.studyYear = studyYear;
        this.instanceIds = List.copyOf(instanceIds);
        this.maxInstances = maxInstances;
    }

    /**
     * Checks that the teacher may be allocated the specified hours of work in
     * the specified instance. The hours must be positive. Work in an instance
     * the teacher already has is always allowed, because it does not add a
     * new instance.
     *
     * @param instanceId     The instance the teacher would get work in.
     * @param allocatedHours The hours that would be allocated.
     * @throws RejectedException If the hours are not positive, or the teacher
     *                           would exceed the maximum.
     */
    public void checkAllocationAllowed(String instanceId, int allocatedHours) throws RejectedException {
        if (allocatedHours <= 0) {
            throw new RejectedException("The number of hours must be greater than 0.");
        }
        if (instanceIds.contains(instanceId)) {
            return;
        }
        if (instanceIds.size() >= maxInstances) {
            throw new RejectedException("Not allowed: " + teacher.nameAndId() + " already teaches "
                    + instanceIds.size() + " course instances in " + studyPeriod + " " + studyYear
                    + " " + instanceIds + ", and the maximum is " + maxInstances
                    + ". " + instanceId + " would be one too many.");
        }
    }

    /**
     * @param instanceId An instance the teacher is being allocated work in.
     * @return The number of instances the teacher has in the period once
     *         that instance is included.
     */
    public int instanceCountWith(String instanceId) {
        return instanceIds.contains(instanceId) ? instanceIds.size() : instanceIds.size() + 1;
    }
}

package se.kth.iv1351.teachalloc.model;

/**
 * The hours of one activity in one course instance that are allocated to
 * one teacher, together with that teacher's salary.
 *
 * @param employmentId   The teacher, e.g. EMP006.
 * @param activityName   The activity, e.g. Lecture.
 * @param allocatedHours The allocated hours, BEFORE the factor is applied.
 * @param factor         The activity's factor, e.g. 3.6 for a lecture.
 * @param monthlySalary  The teacher's most recent monthly salary, or
 *                       <code>null</code> if the teacher has no salary.
 */
public record Allocation(String employmentId, String activityName, int allocatedHours,
                         double factor, Double monthlySalary) {
}

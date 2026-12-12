package se.kth.iv1351.teachalloc.model;

import java.util.List;

/**
 * Everything read from the database to calculate the teaching cost of one
 * course instance. The DAO reads all of it in one transaction, so that the
 * values belong together even if someone changes the data at the same time.
 *
 * @param instance          The course instance, or <code>null</code> if it does not exist.
 * @param plannedActivities The instance's planned activities.
 * @param allocations       The instance's allocations, with each teacher's salary.
 * @param monthlySalaries   The most recent monthly salary of every employee.
 */
public record TeachingCostInputs(CourseInstance instance, List<PlannedActivity> plannedActivities,
                                 List<Allocation> allocations, List<Double> monthlySalaries) {
}

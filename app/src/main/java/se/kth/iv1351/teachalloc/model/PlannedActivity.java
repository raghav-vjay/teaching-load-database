package se.kth.iv1351.teachalloc.model;

/**
 * The planned hours of one teaching activity in one course instance.
 *
 * @param activityName The activity, e.g. Lecture.
 * @param plannedHours The planned hours, BEFORE the factor is applied.
 * @param factor       The activity's factor, e.g. 3.6 for a lecture.
 */
public record PlannedActivity(String activityName, int plannedHours, double factor) {
}

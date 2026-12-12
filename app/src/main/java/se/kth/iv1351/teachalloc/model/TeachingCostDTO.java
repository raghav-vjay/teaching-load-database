package se.kth.iv1351.teachalloc.model;

/**
 * Specifies a read-only view of the teaching cost of one course instance.
 * This is what the view gets to see; it cannot change anything.
 */
public interface TeachingCostDTO {
    /**
     * @return The course code, e.g. IX1500.
     */
    public String getCourseCode();

    /**
     * @return The course instance id, e.g. 2025-50413.
     */
    public String getInstanceId();

    /**
     * @return The study period, P1-P4.
     */
    public String getStudyPeriod();

    /**
     * @return The planned cost in SEK.
     */
    public double getPlannedCost();

    /**
     * @return The actual (allocated) cost in SEK.
     */
    public double getActualCost();
}

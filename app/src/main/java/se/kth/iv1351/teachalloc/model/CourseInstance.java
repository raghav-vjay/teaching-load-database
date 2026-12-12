package se.kth.iv1351.teachalloc.model;

/**
 * One course instance, as read from the database.
 *
 * @param instanceId  The instance's id, e.g. 2025-50413.
 * @param courseCode  The code of the course it is an instance of, e.g. IX1500.
 * @param studyPeriod The period it is given in, P1-P4.
 * @param studyYear   The year it is given in.
 * @param numStudents The number of registered students.
 */
public record CourseInstance(String instanceId, String courseCode, String studyPeriod,
                             int studyYear, int numStudents) {

    /**
     * Creates a copy of this instance with more (or, if negative, fewer)
     * registered students. Whether the new number is allowed is checked by
     * the database (max_students and num_students >= 0).
     *
     * @param count The number of students to add.
     * @return A copy with the new number of students.
     */
    public CourseInstance withAddedStudents(int count) {
        return new CourseInstance(instanceId, courseCode, studyPeriod, studyYear,
                numStudents + count);
    }
}

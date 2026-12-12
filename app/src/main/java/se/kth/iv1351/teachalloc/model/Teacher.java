package se.kth.iv1351.teachalloc.model;

/**
 * A teacher, as read from the database.
 *
 * @param employmentId The teacher's employment id, e.g. EMP006.
 * @param firstName    The teacher's first name.
 * @param lastName     The teacher's last name.
 */
public record Teacher(String employmentId, String firstName, String lastName) {

    /**
     * @return The teacher's name and employment id, e.g. Fredrik Falk (EMP006).
     */
    public String nameAndId() {
        return firstName + " " + lastName + " (" + employmentId + ")";
    }
}

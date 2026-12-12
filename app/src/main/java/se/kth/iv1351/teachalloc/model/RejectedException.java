package se.kth.iv1351.teachalloc.model;

/**
 * Thrown when a business rule does not allow an operation, for example when
 * a teacher would teach in more than four course instances in one period, or
 * when the teaching cost of an instance outside the current year is asked
 * for. Nothing has been changed when this is thrown.
 */
public class RejectedException extends Exception {
    private static final long serialVersionUID = 1L;

    /**
     * Creates a new instance with the specified reason.
     *
     * @param reason Why the operation was rejected.
     */
    public RejectedException(String reason) {
        super(reason);
    }
}

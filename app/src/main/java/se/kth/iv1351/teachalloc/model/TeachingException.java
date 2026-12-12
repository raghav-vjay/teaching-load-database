package se.kth.iv1351.teachalloc.model;

/**
 * Thrown when an operation in the teaching allocation program fails, for
 * example because the database could not be reached, or because a course
 * instance or teacher does not exist. Nothing has been changed when this is
 * thrown.
 */
public class TeachingException extends Exception {
    private static final long serialVersionUID = 1L;

    /**
     * Creates a new instance with the specified reason.
     *
     * @param reason Why the exception was thrown.
     */
    public TeachingException(String reason) {
        super(reason);
    }

    /**
     * Creates a new instance with the specified reason and cause.
     *
     * @param reason Why the exception was thrown.
     * @param rootCause The exception that caused this exception to be thrown.
     */
    public TeachingException(String reason, Throwable rootCause) {
        super(reason, rootCause);
    }
}

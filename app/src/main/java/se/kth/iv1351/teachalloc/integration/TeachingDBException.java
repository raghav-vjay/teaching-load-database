package se.kth.iv1351.teachalloc.integration;

/**
 * Thrown when a call to the teaching allocation database fails.
 */
public class TeachingDBException extends Exception {
    private static final long serialVersionUID = 1L;

    /**
     * Creates a new instance with the specified reason.
     *
     * @param reason Why the exception was thrown.
     */
    public TeachingDBException(String reason) {
        super(reason);
    }

    /**
     * Creates a new instance with the specified reason and cause.
     *
     * @param reason Why the exception was thrown.
     * @param rootCause The exception that caused this exception to be thrown.
     */
    public TeachingDBException(String reason, Throwable rootCause) {
        super(reason, rootCause);
    }
}

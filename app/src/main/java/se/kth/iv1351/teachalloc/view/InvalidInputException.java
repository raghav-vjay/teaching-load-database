package se.kth.iv1351.teachalloc.view;

/**
 * Thrown by the view when a command is typed incorrectly, e.g. with a
 * parameter missing or a word where a number is expected. It belongs to the
 * view because only the view knows how commands are written.
 */
class InvalidInputException extends Exception {
    private static final long serialVersionUID = 1L;

    /**
     * @param message What is wrong with the input, and how to write it instead.
     */
    InvalidInputException(String message) {
        super(message);
    }
}

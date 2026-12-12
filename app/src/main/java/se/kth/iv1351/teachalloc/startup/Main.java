package se.kth.iv1351.teachalloc.startup;

import se.kth.iv1351.teachalloc.controller.Controller;
import se.kth.iv1351.teachalloc.integration.TeachingDBException;
import se.kth.iv1351.teachalloc.view.BlockingInterpreter;

/**
 * Starts the teaching allocation program.
 */
public class Main {
    /**
     * @param args There are no command line arguments.
     */
    public static void main(String[] args) {
        try {
            new BlockingInterpreter(new Controller()).handleCmds();
        } catch (TeachingDBException tdbe) {
            System.out.println("Could not connect to the database.");
            tdbe.printStackTrace();
        }
    }
}

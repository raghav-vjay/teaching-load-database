/*
 * Based on the jdbc-bank example, The MIT License (MIT),
 * Copyright (c) 2020 Leif Lindbäck. See the bank example for the full license text.
 */

package se.kth.iv1351.teachalloc.view;

import java.util.Locale;
import java.util.Scanner;

import se.kth.iv1351.teachalloc.controller.Controller;
import se.kth.iv1351.teachalloc.model.CourseInstance;
import se.kth.iv1351.teachalloc.model.TeachingCostDTO;

/**
 * Reads and interprets user commands. This command interpreter is blocking, the user
 * interface does not react to user input while a command is being executed.
 *
 * All input and output of the program is here: the controller and the model
 * never read from or print to the console.
 */
public class BlockingInterpreter {
    private static final String PROMPT = "> ";
    private static final String COST_TABLE_FORMAT = "%-11s | %-15s | %-6s | %19s | %18s%n";
    private final Scanner console = new Scanner(System.in);
    private final Controller ctrl;
    private boolean keepReceivingCmds = false;

    /**
     * Creates a new instance that will use the specified controller for all operations.
     *
     * @param ctrl The controller used by this instance.
     */
    public BlockingInterpreter(Controller ctrl) {
        this.ctrl = ctrl;
    }

    /**
     * Stops the command interpreter.
     */
    public void stop() {
        keepReceivingCmds = false;
    }

    /**
     * Interprets and performs user commands. This method will not return until the
     * UI has been stopped. The UI is stopped either when the user gives the
     * "quit" command, or when the method <code>stop()</code> is called.
     */
    public void handleCmds() {
        printWelcome();
        keepReceivingCmds = true;
        while (keepReceivingCmds) {
            try {
                CmdLine cmdLine = new CmdLine(readNextLine());
                switch (cmdLine.getCmd()) {
                    case HELP:
                        printHelp();
                        break;
                    case COST:
                        showCost(cmdLine);
                        break;
                    case ADDSTUDENTS:
                        addStudents(cmdLine);
                        break;
                    case ALLOCATE:
                        allocate(cmdLine);
                        break;
                    case DEALLOCATE:
                        deallocate(cmdLine);
                        break;
                    case ADDACTIVITY:
                        addActivity(cmdLine);
                        break;
                    case QUIT:
                        keepReceivingCmds = false;
                        break;
                    default:
                        System.out.println("illegal command, type help to list the commands");
                }
            } catch (InvalidInputException iie) {
                System.out.println(iie.getMessage());
            } catch (Exception e) {
                printFailure(e);
            }
        }
    }

    private void showCost(CmdLine cmdLine) throws Exception {
        requireParameters(cmdLine, 1);
        TeachingCostDTO cost = ctrl.getTeachingCost(cmdLine.getParameter(0));
        System.out.printf(Locale.ROOT, COST_TABLE_FORMAT, "Course Code", "Course Instance", "Period",
                "Planned Cost (KSEK)", "Actual Cost (KSEK)");
        System.out.printf(Locale.ROOT, COST_TABLE_FORMAT, cost.getCourseCode(), cost.getInstanceId(),
                cost.getStudyPeriod(), toKsek(cost.getPlannedCost()), toKsek(cost.getActualCost()));
    }

    private void addStudents(CmdLine cmdLine) throws Exception {
        requireParameters(cmdLine, 2);
        int count = parseWholeNumber(cmdLine.getParameter(1), "The number of students");
        CourseInstance changed = ctrl.addStudents(cmdLine.getParameter(0), count);
        System.out.println(changed.courseCode() + " " + changed.instanceId() + " now has "
                + changed.numStudents() + " students (was " + (changed.numStudents() - count)
                + "). The planned examination and administration hours were recalculated.");
    }

    private void allocate(CmdLine cmdLine) throws Exception {
        requireParameters(cmdLine, 4);
        String teacher = cmdLine.getParameter(0);
        String instance = cmdLine.getParameter(1);
        String activity = cmdLine.getParameter(2);
        int hours = parseWholeNumber(cmdLine.getParameter(3), "The number of hours");
        int instanceCount = ctrl.allocate(teacher, instance, activity, hours);
        System.out.println("Allocated " + hours + " h " + activity + " in " + instance + " to "
                + teacher + ". " + teacher + " now teaches " + instanceCount
                + " course instance(s) in that period.");
    }

    private void deallocate(CmdLine cmdLine) throws Exception {
        requireParameters(cmdLine, 3);
        String teacher = cmdLine.getParameter(0);
        String instance = cmdLine.getParameter(1);
        String activity = cmdLine.getParameter(2);
        ctrl.deallocate(teacher, instance, activity);
        System.out.println("Deallocated " + activity + " in " + instance + " from " + teacher + ".");
    }
        private void addActivity(CmdLine cmdLine) throws Exception {
        requireParameters(cmdLine, 4);
        String activity = cmdLine.getParameter(0);
        double factor = parseDecimalNumber(cmdLine.getParameter(1), "The factor");
        String instance = cmdLine.getParameter(2);
        int hours = parseWholeNumber(cmdLine.getParameter(3), "The number of hours");
        ctrl.addActivity(activity, factor, instance, hours);
        System.out.println("Added activity " + activity + " (factor " + factor + ") and planned "
                + hours + " h of it in " + instance + ". Allocate a teacher with the allocate command.");
    }
    private void printHelp() {
        for (Command command : Command.values()) {
            if (command != Command.ILLEGAL_COMMAND) {
                System.out.println(usageOf(command));
            }
        }
    }

    private String usageOf(Command command) {
        if (command.getExample().isEmpty()) {
            return command.getSyntax();
        }
        return String.format("%-52s e.g. %s", command.getSyntax(), command.getExample());
    }

    private void printWelcome() {
        try {
            System.out.println("Connected. Current year: " + ctrl.getCurrentYear() + ".");
        } catch (Exception e) {
            printFailure(e);
        }
        System.out.println("Type help to list the commands.");
    }

    /**
     * Prints why an operation failed, followed by the first line of each cause.
     */
    private void printFailure(Exception e) {
        System.out.println("Operation failed: " + e.getMessage());
        for (Throwable cause = e.getCause(); cause != null; cause = cause.getCause()) {
            String message = String.valueOf(cause.getMessage());
            System.out.println("  caused by: " + message.lines().findFirst().orElse(""));
        }
    }

    /**
     * Checks that the command line has at least the specified number of parameters.
     *
     * @throws InvalidInputException With the command's usage, if parameters are missing.
     */
    private void requireParameters(CmdLine cmdLine, int count) throws InvalidInputException {
        // CmdLine (from the bank example) returns "" as the first parameter of a
        // command typed without parameters, and null for other missing ones.
        String lastRequired = cmdLine.getParameter(count - 1);
        if (lastRequired == null || lastRequired.isBlank()) {
            throw new InvalidInputException("Usage: " + usageOf(cmdLine.getCmd()));
        }
    }
    private double parseDecimalNumber(String text, String whatItIs) throws InvalidInputException {
        try {
            return Double.parseDouble(text);
        } catch (NumberFormatException nfe) {
            throw new InvalidInputException(whatItIs + " must be a number, not " + text + ".");
        }
    }
    /**
     * @throws InvalidInputException If the text is not a whole number.
     */
    private int parseWholeNumber(String text, String whatItIs) throws InvalidInputException {
        try {
            return Integer.parseInt(text);
        } catch (NumberFormatException nfe) {
            throw new InvalidInputException(whatItIs + " must be a whole number, not " + text + ".");
        }
    }

    private String toKsek(double sek) {
        return String.format(Locale.ROOT, "%.1f", sek / 1000);
    }

    private String readNextLine() {
        System.out.print(PROMPT);
        if (!console.hasNextLine()) {   // input ended (e.g. Ctrl+D): quit cleanly
            keepReceivingCmds = false;
            return "quit";
        }
        return console.nextLine();
    }
}

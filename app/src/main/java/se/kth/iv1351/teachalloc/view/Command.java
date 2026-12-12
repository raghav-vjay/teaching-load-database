/*
 * Based on the jdbc-bank example, The MIT License (MIT),
 * Copyright (c) 2020 Leif Lindbäck. See the bank example for the full license text.
 */

package se.kth.iv1351.teachalloc.view;

/**
 * Defines all commands that can be performed by a user of the program, and
 * how each one is written.
 */
public enum Command {
    /**
     * Lists all commands.
     */
    HELP("help", ""),
    /**
     * Shows the planned and actual teaching cost of a course instance in the
     * current year.
     */
    COST("cost <instance id>", "cost 2025-50600"),
    /**
     * Adds registered students to a course instance; a negative number removes them.
     */
    ADDSTUDENTS("addstudents <instance id> <number>", "addstudents 2025-50600 100"),
    /**
     * Allocates hours of a planned activity to a teacher.
     */
    ALLOCATE("allocate <teacher> <instance id> <activity> <hours>", "allocate EMP006 2025-50605 Lecture 20"),
    /**
     * Removes a teacher's allocation of an activity.
     */
    DEALLOCATE("deallocate <teacher> <instance id> <activity>", "deallocate EMP006 2025-50605 Lecture"),
    /**
     * Adds a new teaching activity and plans it in a course instance.
     */
    ADDACTIVITY("addactivity <name> <factor> <instance id> <hours>", "addactivity Exercise 2.0 2025-50413 30"),
    /**
     * Leave the program.
     */
    QUIT("quit", ""),
    /**
     * None of the valid commands above was specified.
     */
    ILLEGAL_COMMAND("", "");

    private final String syntax;
    private final String example;

    Command(String syntax, String example) {
        this.syntax = syntax;
        this.example = example;
    }

    /**
     * @return How the command is written, e.g. cost &lt;instance id&gt;
     */
    public String getSyntax() {
        return syntax;
    }

    /**
     * @return An example of the command, or an empty string if it has no parameters.
     */
    public String getExample() {
        return example;
    }
}

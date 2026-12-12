package se.kth.iv1351.teachalloc.model;

import java.util.List;

/**
 * The teaching cost of one course instance, as planned and as actually allocated.
 *
 * <ul>
 * <li>Hourly salary = monthly salary / monthly hours (a full-time month, 160 h).</li>
 * <li>Planned cost = sum of (planned hours x factor) x the AVERAGE hourly salary.</li>
 * <li>Actual cost = sum of (allocated hours x factor x that TEACHER's hourly salary).</li>
 * </ul>
 *
 * All calculations are made here, in the model. The DAO only reads the numbers.
 */
public class TeachingCost implements TeachingCostDTO {
    private final String courseCode;
    private final String instanceId;
    private final String studyPeriod;
    private final double plannedCost;
    private final double actualCost;

    /**
     * Calculates the teaching cost of a course instance.
     *
     * @param inputs       The instance, its planned activities and allocations, and
     *                     all salaries, as read in one transaction. The instance
     *                     must not be <code>null</code>.
     * @param currentYear  The year that counts as the current year.
     * @param monthlyHours The hours in a full-time month.
     * @throws RejectedException If the instance is not given in the current year,
     *                           or the cost cannot be calculated from the data.
     */
    public TeachingCost(TeachingCostInputs inputs, int currentYear, int monthlyHours)
            throws RejectedException {
        CourseInstance instance = inputs.instance();
        if (instance.studyYear() != currentYear) {
            throw new RejectedException("Course instance " + instance.instanceId()
                    + " is given in " + instance.studyYear()
                    + ", not in the current year " + currentYear + ".");
        }
        if (monthlyHours <= 0) {
            throw new RejectedException("monthly_hours must be greater than 0.");
        }
        this.courseCode = instance.courseCode();
        this.instanceId = instance.instanceId();
        this.studyPeriod = instance.studyPeriod();
        this.plannedCost = calculatePlannedCost(inputs.plannedActivities(), inputs.monthlySalaries(),
                monthlyHours);
        this.actualCost = calculateActualCost(inputs.allocations(), monthlyHours);
    }

    @Override
    public String getCourseCode() {
        return courseCode;
    }

    @Override
    public String getInstanceId() {
        return instanceId;
    }

    @Override
    public String getStudyPeriod() {
        return studyPeriod;
    }

    @Override
    public double getPlannedCost() {
        return plannedCost;
    }

    @Override
    public double getActualCost() {
        return actualCost;
    }

    private static double calculatePlannedCost(List<PlannedActivity> plannedActivities,
                                               List<Double> allMonthlySalaries, int monthlyHours)
            throws RejectedException {
        if (allMonthlySalaries.isEmpty()) {
            throw new RejectedException("There are no salaries to calculate an average from.");
        }
        double salarySum = 0;
        for (double salary : allMonthlySalaries) {
            salarySum += salary;
        }
        double averageHourlySalary = salarySum / allMonthlySalaries.size() / monthlyHours;

        double plannedHours = 0;
        for (PlannedActivity activity : plannedActivities) {
            plannedHours += activity.plannedHours() * activity.factor();
        }
        return plannedHours * averageHourlySalary;
    }

    private static double calculateActualCost(List<Allocation> allocations, int monthlyHours)
            throws RejectedException {
        double cost = 0;
        for (Allocation allocation : allocations) {
            if (allocation.monthlySalary() == null) {
                throw new RejectedException("Teacher " + allocation.employmentId()
                        + " has no salary, so the actual cost cannot be calculated.");
            }
            double hourlySalary = allocation.monthlySalary() / monthlyHours;
            cost += allocation.allocatedHours() * allocation.factor() * hourlySalary;
        }
        return cost;
    }
}

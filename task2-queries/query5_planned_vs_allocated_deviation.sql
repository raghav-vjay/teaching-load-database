-- ---- CORRECT: sum each side in its own sub-query, then compare --------
SELECT
    p.instance_id                            AS "Course Instance ID",
    ROUND(p.planned_total)                   AS "Planned Hours",
    ROUND(a.allocated_total)                 AS "Allocated Hours",
    ROUND(100.0 * ABS(a.allocated_total - p.planned_total) / p.planned_total, 1) AS "Diff %"
FROM
    (SELECT pa.instance_id, SUM(pa.planned_hours * ta.factor) AS planned_total
     FROM planned_activity pa
     JOIN teaching_activity ta ON ta.activity_name = pa.activity_name
     GROUP BY pa.instance_id) AS p
JOIN
    (SELECT eaa.instance_id, SUM(eaa.allocated_hours * ta.factor) AS allocated_total
     FROM employee_activity_allocation eaa
     JOIN teaching_activity ta ON ta.activity_name = eaa.activity_name
     GROUP BY eaa.instance_id) AS a
  ON a.instance_id = p.instance_id
WHERE ABS(a.allocated_total - p.planned_total) > 0.15 * p.planned_total
ORDER BY p.instance_id;


-- ---- WRONG: join the two tables first, then sum ----------------------
SELECT ci.instance_id                            AS "Course Instance ID (WRONG)",
       ROUND(SUM(pa.planned_hours  * tap.factor)) AS "Planned Hours",
       ROUND(SUM(eaa.allocated_hours * taa.factor)) AS "Allocated Hours",
       ROUND(100.0 * ABS(SUM(eaa.allocated_hours * taa.factor) - SUM(pa.planned_hours * tap.factor))
             / SUM(pa.planned_hours * tap.factor), 1) AS "Diff %"
FROM course_instance ci
JOIN planned_activity pa              ON pa.instance_id   = ci.instance_id
JOIN teaching_activity tap            ON tap.activity_name = pa.activity_name
JOIN employee_activity_allocation eaa ON eaa.instance_id  = ci.instance_id
JOIN teaching_activity taa            ON taa.activity_name = eaa.activity_name
GROUP BY ci.instance_id
HAVING ABS(SUM(eaa.allocated_hours * taa.factor) - SUM(pa.planned_hours * tap.factor))
       > 0.15 * SUM(pa.planned_hours * tap.factor)
ORDER BY ci.instance_id;

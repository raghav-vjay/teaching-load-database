# Teaching-load database (PostgreSQL)

A relational database for planning university course offerings and allocating teaching hours to teachers. Group project for **IV1351 Data Storage Paradigms**, KTH, autumn 2026.

**Team:** Elaheh Farhadi, Ighor Halmenschlager Reis, Raghav Vijay

> Status: Tasks 1 (design) and 2 (SQL) are complete; Task 3 (programmatic access) is in progress.

![ER diagram](docs/er-diagram.png)

## Task 1 — Design

- **15 tables** covering courses, versioned course layouts, course instances, planned activities, people, employees, departments, salaries, skills and teacher allocations.
- **Keys chosen deliberately:** a natural key wherever one stable identifier exists; a generated surrogate key only for composite identities that other tables reference.
- **Referential actions chosen per relationship:** `ON UPDATE CASCADE` everywhere; `ON DELETE` is `CASCADE` for rows owned by a parent, `RESTRICT` for shared parents, `SET NULL` for the optional supervisor link.
- **History:** `course_layout` keeps dated versions (an instance uses the layout valid in its period), and `salary` keeps a dated history.
- **Circular reference:** a department's manager is an employee, and every employee belongs to a department. The manager foreign key is `DEFERRABLE INITIALLY DEFERRED`, so both rows can be inserted in a single transaction.
- **Business rule in the database:** a PL/pgSQL trigger stops any teacher being allocated to more than *N* course instances in one study period. *N* is read from a `constants` table, not hard-coded:

```
ERROR:  Allocation rejected: teacher EMP006 would be allocated to 3 course instances
        in period P1/2025 (maximum is 2).
```

## Task 2 — SQL and performance

| Query | Technique |
|---|---|
| Planned hours per course instance | Pivot by activity type (`SUM(CASE …)`), weighted by each activity's preparation factor |
| Allocated hours per teacher and instance | Join across seven tables |
| One teacher's load across the year | Filtered version of the above |
| Teachers on more than one course in a period | `COUNT(DISTINCT …)` + `HAVING` |
| Planned vs allocated deviation above 15 % | Sums computed in separate subqueries; the file also shows the wrong *join-then-sum* version, which double-counts rows |

Examination and administration hours are **computed from formulas** using `INSERT … SELECT` (based on the number of students and the course's credits), not typed in.

**Performance:** `task2-performance/` loads about 1.3 million rows (12,500 teachers, 50,000 instances, 1,000,000 allocations) using `generate_series`. The script then compares `EXPLAIN ANALYZE` plans before and after adding **indexes** and **materialized views**, and shows a materialized view going stale until it is refreshed with `REFRESH`.

## Run

```bash
createdb teaching_load
psql -d teaching_load -f create_database.sql
psql -d teaching_load -f insert_data.sql
psql -d teaching_load -f task2-queries/query1.sql
```

Tested on PostgreSQL 16. `task1-design/insert_data_task1.sql` is the smaller Task 1 dataset; the `.asta` files are the conceptual and physical models (Astah).

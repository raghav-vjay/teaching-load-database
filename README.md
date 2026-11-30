# Teaching-Load Database (PostgreSQL)

A relational database for planning university course offerings and allocating teaching hours to teachers, from the ER model to tuned analytical SQL.

| Course | Term | Type | Tools |
|---|---|---|---|
| IV1351 Data Storage Paradigms, KTH | Autumn 2026 | Team of 3 (with Elaheh Farhadi and Ighor Halmenschlager Reis) | PostgreSQL 16, PL/pgSQL, Astah |

> **Status:** Task 1 (design) and Task 2 (SQL) are complete; Task 3 (programmatic access) is in progress.

![ER diagram](docs/er-diagram.png)

## Highlights

- **15-table schema:** natural keys where a single stable identifier exists, generated surrogate keys only where needed; `CHECK` constraints; delete/update rules chosen for each relationship.
- **History and versioning:** course layouts are versioned by date, so each course instance uses the rules valid in its period; salaries keep a dated history.
- **Circular reference solved:** a department's manager is an employee, and every employee belongs to a department. The manager foreign key is `DEFERRABLE INITIALLY DEFERRED`, so both rows can be inserted in one transaction.
- **Business rule in the database:** a PL/pgSQL trigger stops any teacher being allocated to more than *N* course instances per period, with *N* read from a `constants` table:
  ```
  ERROR:  Allocation rejected: teacher EMP006 would be allocated to 3 course instances
          in period P1/2025 (maximum is 2).
  ```
- **Performance:** about 1.3 million generated rows, `EXPLAIN ANALYZE` plans compared before and after adding indexes and materialized views, and a demonstration of a materialized view going stale until it's refreshed.

## Contents

| Path | Contents |
|---|---|
| `create_database.sql` | Schema, constraints and trigger |
| `insert_data.sql` | Sample data; examination and administration hours are computed from formulas with `INSERT … SELECT` |
| [task1-design/](task1-design) | Conceptual and physical models (Astah) and the smaller Task 1 dataset |
| [task2-queries/](task2-queries) | `query1` planned hours per instance · `query2` allocated hours per teacher · `query3` one teacher's load · `query4` teachers on several courses in a period · `query5` planned vs allocated hours deviating by more than 15 % (with the wrong *join-then-sum* version for comparison) |
| [task2-performance/](task2-performance) | Bulk data generation; query plans, indexes and materialized views |
| [docs/](docs) | ER diagram and the Task 1 and Task 2 reports |

## How to run

```bash
createdb teaching_load
psql -d teaching_load -f create_database.sql
psql -d teaching_load -f insert_data.sql
psql -d teaching_load -f task2-queries/query1_planned_hours_per_instance.sql
```

Tested on PostgreSQL 16.

## Notes & credits

- Group project. All three members contributed to and can explain every part of the solution (see the declaration in the reports).

---
*Part of [Raghav Vijay's portfolio](https://github.com/raghav-vjay) · BSc Information and Communication Technology, KTH Royal Institute of Technology*

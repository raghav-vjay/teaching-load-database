# Teaching-Load Planning Database

**A PostgreSQL database for planning university course offerings and allocating teaching hours to teachers,** from the data model through to tuned analytical SQL, with business rules enforced inside the database.

`PostgreSQL` · `PL/pgSQL` · `data modelling` · `SQL` · `query optimisation` · `materialized views`

![ER diagram](docs/er-diagram.png)

## Highlights

- **15-table normalised schema:** natural keys where a single stable identifier exists and generated surrogate keys only where needed, `CHECK` constraints, and delete/update rules chosen for each relationship.
- **History and versioning:** course layouts are versioned by date, so each course instance uses the rules valid in its period; salaries keep a dated history.
- **Circular reference solved:** a department's manager is an employee, and every employee belongs to a department. The manager foreign key is `DEFERRABLE INITIALLY DEFERRED`, so both rows can be created in one transaction.
- **Business rule in the database:** a PL/pgSQL trigger stops any teacher being allocated to more than *N* course instances per period, with *N* stored in a settings table rather than hard-coded:
  ```
  ERROR:  Allocation rejected: teacher EMP006 would be allocated to 3 course instances
          in period P1/2025 (maximum is 2).
  ```
- **Analytical SQL:** hour reports pivoted by activity type (`SUM(CASE …)`), joins across seven tables, and a deliberate comparison showing how joining before summing double-counts rows.
- **Performance tuning:** about 1.3 million generated rows, `EXPLAIN ANALYZE` plans compared before and after adding indexes and materialized views, and a test showing a materialized view going stale until it's refreshed.

## Getting started

```bash
createdb teaching_load
psql -d teaching_load -f create_database.sql
psql -d teaching_load -f insert_data.sql
psql -d teaching_load -f queries/query1_planned_hours_per_instance.sql
```

Tested on PostgreSQL 16.

## Project structure

| Path | Contents |
|---|---|
| `create_database.sql` | Schema, constraints and trigger |
| `insert_data.sql` | Sample data; examination and administration hours are calculated by formula (`INSERT … SELECT`) |
| `queries/` | `query1` planned hours per instance · `query2` allocated hours per teacher · `query3` one teacher's yearly load · `query4` teachers on several courses in a period · `query5` instances where allocated hours deviate from planned by more than 15 % |
| `performance/` | Bulk data generator; query plans, indexes and materialized views |
| `design/` | Conceptual and physical models (Astah) and a small seed dataset |
| `docs/` | ER diagram and design/SQL reports |

## Background

Built as a team project for **IV1351 Data Storage Paradigms** at KTH Royal Institute of Technology (autumn 2026) by **Raghav Vijay**, **Elaheh Farhadi** and **[Ighor Halmenschlager Reis](https://github.com/Ighorreis97)**. All three of us worked on every part. Status: the design and SQL phases are complete; the application-access phase is in progress.

---
*Raghav Vijay · BSc Information and Communication Technology, KTH · [github.com/raghav-vjay](https://github.com/raghav-vjay)*

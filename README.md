# Teaching-Load Planning Database

**A PostgreSQL database that helps a university department plan its courses and share out teaching hours fairly, with the business rules enforced by the database itself.**

Every term, someone has to work out how many hours each course needs (lectures, labs, exams, admin) and which teacher covers what, without overloading anyone. We designed the database for that job from scratch: the data model, the SQL reports a director of studies would need, and the indexes and views that keep those reports fast with a million rows.

`PostgreSQL` · `PL/pgSQL` · `data modelling` · `SQL` · `query optimisation` · `materialized views`

![ER diagram](docs/er-diagram.png)

## Highlights

- **15-table normalised schema:** natural keys where a stable identifier exists and generated keys only where needed, `CHECK` constraints, and delete/update rules chosen per relationship.
- **History built in:** course layouts are versioned by date, so each course instance follows the rules that applied in its period, and salaries keep a dated history.
- **A chicken-and-egg problem solved:** a department's manager is an employee, but every employee belongs to a department. The manager foreign key is `DEFERRABLE INITIALLY DEFERRED`, so both rows can be created in one transaction.
- **Rules live in the database:** a trigger stops a teacher from being given too many course instances in one period. The limit comes from a settings table, so it can change without touching code.
- **Reports that are actually right:** a query deliberately shows how joining before summing double-counts hours, next to the correct version.
- **Tuned for scale:** about 1.3 million generated rows, `EXPLAIN ANALYZE` before and after indexes and materialized views, and a demonstration of a materialized view going stale until it's refreshed.

## See it in action

Real output from the sample data in this repo (some column names shortened to fit).

**Planned hours per course instance**, broken down by activity (`query1`):

```text
 Course Code | Instance   | Period | #Students | Lecture | Tutorial | Lab | Seminar | Other | Admin | Exam | Total
-------------+------------+--------+-----------+---------+----------+-----+---------+-------+-------+------+------
 DD1337      | 2025-50601 | P1     |       250 |     144 |       48 | 115 |       0 |   400 |    93 |  213 |  1013
 ID1354      | 2025-50600 | P1     |       120 |     108 |        0 |  58 |       0 |   300 |    67 |  119 |   652
 IV1351      | 2025-50273 | P2     |       200 |      72 |      192 |  96 |     144 |   650 |    83 |  177 |  1414
 SF1624      | 2025-50602 | P3     |       180 |     158 |      144 |   0 |       0 |   250 |    79 |  163 |   794
 ...
```

Admin and exam hours aren't typed in; they're calculated from the number of students and credits by formula when the data is inserted.

**Which courses are badly under-staffed?** Instances where allocated hours differ from planned by more than 15 % (`query5`):

```text
 Course Instance ID | Planned Hours | Allocated Hours | Diff %
--------------------+---------------+-----------------+--------
 2025-50273         |          1414 |             764 |   46.0
 2025-50413         |           688 |             488 |   29.1
```

The same query written the naive way (join everything, then sum) inflates the numbers several times over and flags the wrong courses. The file keeps both versions side by side to show why:

```text
 Course Instance ID (WRONG) | Planned Hours | Allocated Hours | Diff %
----------------------------+---------------+-----------------+--------
 2025-50273                 |          9898 |            5348 |   46.0
 2025-50600                 |          3910 |            3258 |   16.7
 ...
```

**The workload rule at work.** Lower the limit to two instances per period, then try to give a teacher a third:

```sql
UPDATE constants SET value = 2 WHERE name = 'max_instances_per_period';
INSERT INTO employee_activity_allocation (employment_id, instance_id, activity_name, allocated_hours)
VALUES ('EMP006', '2025-50600', 'Lecture', 20);
```
```text
ERROR:  Allocation rejected: teacher EMP006 would be allocated to 3 course instances
        in period P1/2025 (maximum is 2).
```

The trigger counts *distinct* course instances, so a teacher giving both the lectures and the labs of one course still counts once.

## Skills this project shows

| Skill | Where to look |
|---|---|
| **Data modelling** | Conceptual and physical models in `design/`, ER diagram, normalisation |
| **Schema design** | Keys, constraints, versioning and deferred foreign keys in `create_database.sql` |
| **PL/pgSQL** | The workload trigger reading its limit from `constants` |
| **Analytical SQL** | Pivots with `SUM(CASE …)`, joins across seven tables, aggregation pitfalls in `queries/` |
| **Performance tuning** | Bulk data generation, `EXPLAIN ANALYZE`, indexes and materialized views in `performance/` |
| **Teamwork** | Built by three people who all worked on every part |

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
| `insert_data.sql` | Sample data; exam and admin hours are calculated by formula (`INSERT … SELECT`) |
| `queries/` | `query1` planned hours per instance · `query2` allocated hours per teacher · `query3` one teacher's yearly load · `query4` teachers on several courses in a period · `query5` planned vs allocated deviation over 15 % |
| `performance/` | Bulk data generator; query plans, indexes and materialized views |
| `design/` | Conceptual and physical models (Astah) and a small seed dataset |
| `docs/` | ER diagram and the design/SQL reports |

## Background

This is our team project for **IV1351 Data Storage Paradigms** at KTH Royal Institute of Technology (autumn 2026), built by **Raghav Vijay**, **Elaheh Farhadi** and **[Ighor Halmenschlager Reis](https://github.com/Ighorreis97)**. All three of us worked on every part. The design and SQL phases are done; the application phase is in progress.

---
*Raghav Vijay · BSc Information and Communication Technology, KTH · [github.com/raghav-vjay](https://github.com/raghav-vjay)*

# Teaching-Load Planning Database

A PostgreSQL database and a Java command-line program that help a university department plan its courses, share out teaching hours fairly and work out what the teaching costs.

Every term, someone has to work out how many hours each course needs (lectures, labs, exams, admin) and which teacher covers what, without overloading anyone. We built this in three stages. First we designed the data model, then we wrote the SQL reports a director of studies would need and tuned them for a million rows, and finally we wrote a Java program that reads and updates the database through JDBC, using transactions and row locking.

`PostgreSQL` · `PL/pgSQL` · `Java` · `JDBC` · `transactions` · `data modelling` · `SQL` · `query optimisation`

![ER diagram](docs/er-diagram.png)

## Highlights

- The schema has 14 normalised tables, with natural keys where a stable identifier exists and generated keys only where needed, `CHECK` constraints, and delete/update rules chosen per relationship.
- Course layouts are versioned by date, so each course instance follows the rules that applied in its period, and salaries keep a dated history.
- A department's manager is an employee, but every employee belongs to a department. The manager foreign key is `DEFERRABLE INITIALLY DEFERRED`, so both rows can be created in one transaction.
- Triggers keep the data consistent. One stops a teacher from being given more than four course instances in a period (the limit comes from a settings table), one stops a course instance from having more students than its layout allows, and two create the exam and admin hours for a new instance and recalculate them whenever its number of students changes.
- The Java program follows the MVC and layer patterns. The controller and model contain no input or output code, and the DAO is the only class with SQL.
- Auto-commit is off, so the program decides where each transaction starts and ends. Before the program acts on a row, it locks it (`SELECT … FOR UPDATE` or `FOR NO KEY UPDATE`), so no other transaction can change the row in the meantime. The cost report reads all its data in one `REPEATABLE READ` transaction.
- One query shows how joining before summing double-counts hours, next to the correct version.
- We tuned queries on about 1.3 million generated rows, comparing `EXPLAIN ANALYZE` before and after adding indexes and materialized views.

## The Java program

The program connects to the database and accepts five commands:

| Command | What it does |
|---|---|
| `cost <instance>` | Planned and actual teaching cost of a course instance in the current year |
| `addstudents <instance> <n>` | Adds students to an instance; the database recalculates its exam and admin hours |
| `allocate <teacher> <instance> <activity> <hours>` | Gives a teacher hours on an activity, if they are under the limit of four instances per period |
| `deallocate <teacher> <instance> <activity>` | Removes that allocation |
| `addactivity <name> <factor> <instance> <hours>` | Creates a new teaching activity and plans hours of it in an instance |

The planned cost uses the average teacher salary, and the actual cost uses the salary of each teacher who is allocated. Both come from the most recent monthly salary divided by 160 working hours.

This is a real session on the sample data in this repo:

```text
Connected. Current year: 2025.
> cost 2025-50600
Course Code | Course Instance | Period | Planned Cost (KSEK) | Actual Cost (KSEK)
ID1354      | 2025-50600      | P1     |               210.0 |              174.7
> addstudents 2025-50600 100
ID1354 2025-50600 now has 220 students (was 120). The planned examination and administration hours were recalculated.
> cost 2025-50600
Course Code | Course Instance | Period | Planned Cost (KSEK) | Actual Cost (KSEK)
ID1354      | 2025-50600      | P1     |               240.0 |              174.7
> allocate EMP006 2025-50605 Lecture 20
Allocated 20 h Lecture in 2025-50605 to EMP006. EMP006 now teaches 4 course instance(s) in that period.
> allocate EMP006 2025-50606 Lecture 20
Operation failed: Not allowed: Fredrik Falk (EMP006) already teaches 4 course instances in P1 2025 [2025-50413, 2025-50601, 2025-50604, 2025-50605], and the maximum is 4. 2025-50606 would be one too many.
> deallocate EMP006 2025-50605 Lecture
Deallocated Lecture in 2025-50605 from EMP006.
> addactivity Exercise 2.0 2025-50413 30
Added activity Exercise (factor 2.0) and planned 30 h of it in 2025-50413. Allocate a teacher with the allocate command.
> allocate EMP001 2025-50413 Exercise 30
Allocated 30 h Exercise in 2025-50413 to EMP001. EMP001 now teaches 1 course instance(s) in that period.
```

Adding 100 students raises the planned cost from 210.0 to 240.0 KSEK, because the trigger adds exam and admin hours in the same transaction. The actual cost stays at 174.7 KSEK until someone is allocated to those new hours.

Afterwards, `query6` shows the teacher who now has Exercise hours (some columns left out here):

```text
    Teacher     | Employment ID | Course Code |     Course Name      | Course Instance | Period | Activity | Allocated Hours | Factor | Hours incl. Factor
----------------+---------------+-------------+----------------------+-----------------+--------+----------+-----------------+--------+--------------------
 Anna Andersson | EMP001        | IX1500      | Discrete Mathematics | 2025-50413      | P1     | Exercise |              30 |    2.0 |               60.0
```

### How the program is built

| Layer | Package | Job |
|---|---|---|
| Startup | `startup` | Creates the layers and starts the command loop |
| View | `view` | Reads commands, prints results and errors |
| Controller | `controller` | Runs each operation as one transaction: reads (and locks) the rows, asks the model, writes, commits |
| Model | `model` | The business rules, such as the cost formulas and the four-instance limit |
| Integration | `integration` | `TeachingDAO`, the only class with SQL; it only creates, reads, updates and deletes |

When allocating hours, the controller first locks the teacher's row with `SELECT … FOR UPDATE`, counts the teacher's distinct course instances in that period, and only then inserts the new allocation. Two allocations for the same teacher started at the same moment therefore run one after the other, and the second one sees the first. The workload trigger in the database checks the same limit, so even a change made outside the program can't break it.

## The SQL reports

Real output from the sample data in this repo, before running the program (some column names shortened to fit).

Planned hours per course instance, broken down by activity (`query1`):

```text
 Course Code | Instance   | Period | #Students | Lecture | Tutorial | Lab | Seminar | Other | Admin | Exam | Total
-------------+------------+--------+-----------+---------+----------+-----+---------+-------+-------+------+------
 DD1337      | 2025-50601 | P1     |       250 |     144 |       48 | 115 |       0 |   400 |    93 |  213 |  1013
 DD1337      | 2025-50606 | P1     |       120 |     130 |        0 |  96 |       0 |   200 |    67 |  119 |   612
 ID1354      | 2025-50600 | P1     |       120 |     108 |        0 |  58 |       0 |   300 |    67 |  119 |   652
 ID1354      | 2025-50603 | P4     |        90 |      72 |        0 |   0 |      54 |   200 |    61 |   97 |   484
 IV1351      | 2025-50273 | P2     |       200 |      72 |      192 |  96 |     144 |   650 |    83 |  177 |  1414
 IV1351      | 2025-50605 | P1     |       150 |      72 |        0 |  96 |      72 |   300 |    73 |  141 |   754
 IX1500      | 2025-50413 | P1     |       150 |     158 |        0 |   0 |     115 |   200 |    73 |  141 |   687
 SF1624      | 2025-50602 | P3     |       180 |     158 |      144 |   0 |       0 |   250 |    79 |  163 |   794
 SF1624      | 2025-50604 | P1     |       100 |     108 |       96 |   0 |       0 |   150 |    63 |  105 |   522
```

Nobody types in the admin and exam hours. A trigger creates them from the number of students and credits when a course instance is inserted.

Courses that are badly under-staffed, meaning instances where allocated hours differ from planned by more than 15 % (`query5`):

```text
 Course Instance ID | Planned Hours | Allocated Hours | Diff %
--------------------+---------------+-----------------+--------
 2025-50273         |          1414 |             764 |   46.0
 2025-50413         |           688 |             488 |   29.1
 2025-50606         |           612 |             482 |   21.2
```

The same query written the naive way (join everything, then sum) inflates the numbers several times over and flags the wrong courses. The file keeps both versions side by side to show why:

```text
 Course Instance ID (WRONG) | Planned Hours | Allocated Hours | Diff %
----------------------------+---------------+-----------------+--------
 2025-50273                 |          9898 |            5348 |   46.0
 2025-50600                 |          3910 |            3258 |   16.7
 ...
```

## Skills this project shows

| Skill | Where to look |
|---|---|
| Data modelling | Conceptual and physical models in `design/`, ER diagram, normalisation |
| Schema design | Keys, constraints, versioning and deferred foreign keys in `create_database.sql` |
| PL/pgSQL | The workload trigger in `create_database.sql`, and the student-limit and exam/admin triggers in `triggers.sql` |
| Analytical SQL | Pivots with `SUM(CASE …)`, multi-table joins and an aggregation pitfall in `queries/` |
| Performance tuning | Bulk data generation, `EXPLAIN ANALYZE`, indexes and materialized views in `performance/` |
| Java and JDBC | Prepared statements, manual commit and rollback, row locks and isolation levels in `app/` |
| Software design | MVC and layered architecture, with input and output only in the view and SQL only in the DAO |
| Teamwork | Built by three people who all worked on every part |

## Getting started

Build the database (the triggers must be created before the data is inserted):

```bash
createdb teaching_load
psql -d teaching_load -f create_database.sql
psql -d teaching_load -f triggers.sql
psql -d teaching_load -f insert_data.sql
psql -d teaching_load -f queries/query1_planned_hours_per_instance.sql
```

Run the program (Java 17 and Maven):

```bash
cd app
export DB_URL=jdbc:postgresql://localhost:5432/teaching_load DB_USER=postgres DB_PASSWORD=...
mvn compile exec:java
```

The connection settings come from environment variables, so no password is stored in the code. Tested on PostgreSQL 16.

## Project structure

| Path | Contents |
|---|---|
| `create_database.sql` | Schema, constraints and the workload trigger |
| `triggers.sql` | Student limit per course instance, and the triggers that create and recalculate exam and admin hours |
| `insert_data.sql` | Sample data, including the extra P1 instances used in the program demo |
| `queries/` | `query1` planned hours per instance · `query2` allocated hours per teacher · `query3` one teacher's yearly load · `query4` teachers on several courses in a period · `query5` planned vs allocated deviation over 15 % · `query6` allocations of teachers with Exercise hours · `query7` teaching cost of every instance, to check the program |
| `app/` | The Java program (Maven project) |
| `performance/` | Bulk data generator; query plans, indexes and materialized views |
| `design/` | Conceptual and physical models (Astah) and the small seed dataset from the design stage |
| `docs/` | ER diagram and the three reports: design, SQL and programmatic access |

## Background

This is our team project for IV1351 Data Storage Paradigms at KTH Royal Institute of Technology (autumn 2026), built by Raghav Vijay, Elaheh Farhadi and [Ighor Halmenschlager Reis](https://github.com/Ighorreis97). All three of us worked on every part.

---
*Raghav Vijay · BSc Information and Communication Technology, KTH · [github.com/raghav-vjay](https://github.com/raghav-vjay)*

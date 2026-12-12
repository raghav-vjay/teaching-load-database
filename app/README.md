# Teaching allocation program

The Java program for Task 3. It reads and updates the teaching-load database through JDBC.

Build the database first (see the main README), then run:

```bash
export DB_URL=jdbc:postgresql://localhost:5432/teaching_load DB_USER=postgres DB_PASSWORD=...
mvn compile exec:java
```

Type `help` to list the commands. The source is in `src/main/java/se/kth/iv1351/teachalloc`, split into the packages `startup`, `view`, `controller`, `model` and `integration`.

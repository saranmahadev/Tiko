# 0003 Document store instead of Drift

Decided for Tiko. Kasvo uses Drift because money needs relational queries and SQL totals. Tiko's records are small documents that are filtered many ways, every change must be undoable, and fields will grow often. One JSON table plus an in-memory store is less code and has no migrations to get wrong. Revisit if start-up with 50,000 tasks is slow (`FND-5`).

# Ramen Warehouse

A mini project to practise **star schema** design and **slowly changing dimensions (SCD Types 1 and 2)** on Postgres.

- `TASKS.md`: the levels. Start here.
- `ANSWERS.md`: the questions to answer in writing.
- `sql/`: your work, one file per level.
- `init/`: the source data (loaded by Docker on first start).
- `run.py`: runs your SQL files. `check.py`: checks each level.
- `solutions/`: my SQL and an answer key. Open a file only after its level passes.

Needs Docker Desktop and Python 3.10+.

Copy .env.example to .env and set a password.

Reset everything, including the source data: `docker compose down -v`, then `docker compose up -d`. 
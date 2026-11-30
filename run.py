"""Run your SQL files against the warehouse database.

    python run.py sql/02_dim_date.sql     run one file
    python run.py --rebuild               drop the dw schema, then run every file in sql/ in order
    python run.py --rebuild solutions     same, using the solutions folder

Each file runs inside one transaction: if any statement fails, nothing from
that file is kept. So do NOT write BEGIN / COMMIT in your files.
"""
import os
import sys
from pathlib import Path
from dotenv import load_dotenv

import psycopg

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")
if not DATABASE_URL:
    sys.exit("DATABASE_URL is not set")


def run_file(conn, path: Path) -> bool:
    sql = path.read_text(encoding="utf-8")
    code_lines = [l for l in sql.splitlines() if l.strip() and not l.strip().startswith("--")]
    if not code_lines:
        print(f"  skip  {path}  (no SQL yet)")
        return True
    try:
        with conn.transaction():
            conn.execute(sql)
        print(f"  ok    {path}")
        return True
    except psycopg.Error as e:
        print(f"  FAIL  {path}\n        {e.diag.message_primary or e}")
        if e.diag.message_hint:
            print(f"        hint: {e.diag.message_hint}")
        return False


def main() -> None:
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    with psycopg.connect(DATABASE_URL, autocommit=True) as conn:
        if args[0] == "--rebuild":
            folder = Path(args[1] if len(args) > 1 else "sql")
            conn.execute("DROP SCHEMA IF EXISTS dw CASCADE")
            print("  dropped schema dw")
            for path in sorted(Path("sql").glob("01_*.sql")) + sorted(
                p for p in folder.glob("*.sql") if not p.name.startswith("01_")
            ):
                if not run_file(conn, path):
                    sys.exit(1)
        else:
            for name in args:
                if not run_file(conn, Path(name)):
                    sys.exit(1)


if __name__ == "__main__":
    main()

"""Initialize a Halcyon Second Brain SQLite database and rebuild vault.js.

Usage:
  python init_db.py                   Creates ~/Documents/DB_Vault/Database1.db with demo data
  python init_db.py --local           Creates ./Database1.db in this folder with demo data
  python init_db.py --blank           Creates an empty schema-only database (no demo rows)
  python init_db.py --force           Overwrites an existing database at the target path
"""
import argparse
import sqlite3
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main() -> int:
    """Create a starter SQLite database from schema.sql (+ seed_demo.sql) and build vault.js."""
    parser = argparse.ArgumentParser(description="Initialize Halcyon Second Brain SQLite DB.")
    parser.add_argument("--db", type=Path, help="Custom target path for Database1.db")
    parser.add_argument("--local", action="store_true", help="Create ./Database1.db in this repo folder")
    parser.add_argument("--blank", action="store_true", help="Create schema only without demo seed data")
    parser.add_argument("--force", action="store_true", help="Overwrite target DB if it already exists")
    args = parser.parse_args()

    if args.db:
        db_path = args.db.expanduser().resolve()
    elif args.local:
        db_path = HERE / "Database1.db"
    else:
        db_path = Path.home() / "Documents" / "DB_Vault" / "Database1.db"

    # Refuse to overwrite an existing vault unless --force is passed explicitly.
    if db_path.exists():
        if not args.force:
            print(f"Database already exists: {db_path}")
            print("Pass --force to recreate it, or run: python build_vault.py")
            return 1
        db_path.unlink()

    db_path.parent.mkdir(parents=True, exist_ok=True)
    schema_sql = (HERE / "schema.sql").read_text(encoding="utf-8")

    conn = sqlite3.connect(db_path)
    try:
        conn.executescript(schema_sql)
        if not args.blank:
            seed_sql = (HERE / "seed_demo.sql").read_text(encoding="utf-8")
            conn.executescript(seed_sql)
        conn.commit()
    finally:
        conn.close()

    mode = "empty schema" if args.blank else "schema + demo data"
    print(f"Initialized {db_path} ({mode})")

    # Immediately export vault.js so the wallpaper works without a second manual command.
    rc = subprocess.call([sys.executable, str(HERE / "build_vault.py"), str(db_path)])
    return rc


if __name__ == "__main__":
    raise SystemExit(main())

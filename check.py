"""Check your warehouse, level by level.

    python check.py        check every level
    python check.py 5      check one level

A failed check prints a hint, not the answer. Checks for a level assume the
levels before it pass, so fix them in order.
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

SQL_FOLDER = Path(os.getenv("SQL_FOLDER", "sql"))

results = []  # (level, passed)


class Checker:
    def __init__(self, conn):
        self.conn = conn

    def one(self, sql, params=None):
        row = self.conn.execute(sql, params).fetchone()
        return None if row is None else (row[0] if len(row) == 1 else row)

    def rows(self, sql, params=None):
        return self.conn.execute(sql, params).fetchall()

    def table_exists(self, name):
        return self.one("SELECT to_regclass(%s) IS NOT NULL", (name,))

    def columns(self, table):
        schema, name = table.split(".")
        return {
            r[0]
            for r in self.rows(
                "SELECT column_name FROM information_schema.columns "
                "WHERE table_schema = %s AND table_name = %s",
                (schema, name),
            )
        }


def check(level, description, test, hint):
    try:
        ok = bool(test())
        error = None
    except psycopg.Error as e:
        ok, error = False, (e.diag.message_primary or str(e))
    results.append((level, ok))
    print(f"  {'PASS' if ok else 'FAIL'}  {description}")
    if not ok:
        if error:
            print(f"        error: {error}")
        print(f"        hint: {hint}")
    return ok


def need_table(c, level, table, required_columns):
    if not check(level, f"{table} exists", lambda: c.table_exists(table),
                 "Create it in the dw schema, with exactly this name."):
        return False
    missing = required_columns - c.columns(table)
    return check(level, f"{table} has the required columns",
                 lambda: not missing,
                 f"Missing: {', '.join(sorted(missing))}. Column names must match TASKS.md.")


# ---------------------------------------------------------------- levels

def level_2(c):
    if not need_table(c, 2, "dw.dim_date",
                      {"date_key", "full_date", "day_of_week", "day_name", "month", "year", "is_weekend"}):
        return
    check(2, "61 rows (1 Nov to 31 Dec 2026)",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_date") == 61,
          "Look up generate_series() with dates. Are both ends included?")
    check(2, "date_key is an integer like 20261101",
          lambda: c.one("SELECT date_key FROM dw.dim_date WHERE full_date = '2026-11-01'") == 20261101,
          "TO_CHAR(date, 'YYYYMMDD') gives text. How do you turn it into an INT?")
    check(2, "date_key is unique",
          lambda: c.one("SELECT COUNT(DISTINCT date_key) FROM dw.dim_date") == 61,
          "Did you run your file twice? A primary key would have stopped the duplicates.")
    check(2, "2026-11-28 is a Saturday, day_of_week 6",
          lambda: c.one("SELECT day_name, day_of_week FROM dw.dim_date WHERE full_date = '2026-11-28'")
          == ("Saturday", 6),
          "Use ISO numbering (EXTRACT(ISODOW ...)). TO_CHAR(..., 'Day') pads with spaces: TRIM it.")
    check(2, "17 weekend days",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_date WHERE is_weekend") == 17,
          "is_weekend should be TRUE for Saturdays and Sundays only.")


def level_3(c):
    if not need_table(c, 3, "dw.dim_menu_item", {"item_sk", "item_id", "item_name", "category"}):
        return
    check(3, "6 menu items, one row each",
          lambda: c.one("SELECT COUNT(*), COUNT(DISTINCT item_id) FROM dw.dim_menu_item") == (6, 6),
          "Load from src.menu_items_2026_11_01. One row per item_id.")
    check(3, "item_sk is a separate surrogate key",
          lambda: c.one("SELECT COUNT(DISTINCT item_sk) FROM dw.dim_menu_item") == 6,
          "Give the dimension its own key (SERIAL or IDENTITY), separate from item_id.")
    check(3, "no price column in the dimension",
          lambda: "price" not in c.columns("dw.dim_menu_item"),
          "Where should the price a customer actually paid live? (See question 4 in ANSWERS.md.)")


def level_4(c):
    if not need_table(c, 4, "dw.dim_customer",
                      {"customer_sk", "customer_id", "name", "ward", "loyalty_tier",
                       "valid_from", "valid_to", "is_current"}):
        return
    check(4, "7 initial versions, valid from 2026-11-01",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_customer WHERE valid_from = '2026-11-01'") == 7,
          "Load src.customers_2026_11_01 with valid_from = DATE '2026-11-01'.")
    check(4, "current rows are open-ended (valid_to = 9999-12-31)",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_customer "
                        "WHERE is_current AND valid_to <> '9999-12-31'") == 0
          and c.one("SELECT COUNT(*) FROM dw.dim_customer WHERE is_current") > 0,
          "A current version has no end yet. Use a far-future date rather than NULL (why?).")
    check(4, "customer_sk is unique; customer_id can repeat",
          lambda: c.one("SELECT COUNT(*) = COUNT(DISTINCT customer_sk) FROM dw.dim_customer")
          and not c.one(
              "SELECT EXISTS (SELECT 1 FROM pg_index i JOIN pg_attribute a "
              "ON a.attrelid = i.indrelid AND a.attnum = ANY(i.indkey) "
              "WHERE i.indrelid = 'dw.dim_customer'::regclass AND i.indisunique "
              "AND i.indnatts = 1 AND a.attname = 'customer_id')"),
          "In SCD Type 2 one customer gets several rows. Is customer_id unique on its own?")


def validity_check(c, level):
    check(level, "every fact points to the customer version valid on the order date",
          lambda: c.one(
              "SELECT COUNT(*) FROM dw.fact_sales f "
              "JOIN dw.dim_date d ON d.date_key = f.date_key "
              "JOIN dw.dim_customer cu ON cu.customer_sk = f.customer_sk "
              "WHERE NOT (d.full_date >= cu.valid_from AND d.full_date < cu.valid_to)") == 0,
          "Joining on customer_id alone isn't enough. Which version was valid on order_date?")


def level_5(c):
    if not need_table(c, 5, "dw.fact_sales",
                      {"order_id", "date_key", "customer_sk", "item_sk", "quantity", "unit_price", "revenue"}):
        return
    check(5, "40 November orders loaded, revenue 47,000 yen",
          lambda: c.one("SELECT COUNT(*), SUM(revenue) FROM dw.fact_sales "
                        "WHERE order_id IN (SELECT order_id FROM src.orders_batch1)") == (40, 47000),
          "One row per order. revenue = quantity x unit_price. Did an INNER JOIN drop rows?")
    check(5, "no missing keys",
          lambda: c.one("SELECT COUNT(*) FROM dw.fact_sales WHERE date_key IS NULL "
                        "OR customer_sk IS NULL OR item_sk IS NULL") == 0,
          "Every fact row needs all three dimension keys.")
    check(5, "facts store surrogate keys, not natural keys",
          lambda: c.one("SELECT COUNT(*) FROM dw.fact_sales f "
                        "LEFT JOIN dw.dim_customer cu ON cu.customer_sk = f.customer_sk "
                        "WHERE cu.customer_sk IS NULL") == 0,
          "customer_sk must come from dw.dim_customer, not from src.")
    validity_check(c, 5)


def level_6(c):
    check(6, "item 5 is now spelled 'Karaage'",
          lambda: c.one("SELECT item_name FROM dw.dim_menu_item WHERE item_id = 5") == "Karaage",
          "Apply src.menu_items_2026_12_01 to the dimension. Type 1 = overwrite.")
    check(6, "still exactly 6 rows (Type 1 keeps no history)",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_menu_item") == 6,
          "Don't insert a new row for a changed item: update the existing one.")
    check(6, "fact table untouched",
          lambda: c.one("SELECT COUNT(*) FROM dw.fact_sales f "
                        "JOIN dw.dim_menu_item m ON m.item_sk = f.item_sk") ==
          c.one("SELECT COUNT(*) FROM dw.fact_sales"),
          "Every fact item_sk should still find its menu item.")


def snapshot(c):
    return c.rows("SELECT customer_sk, customer_id, name, ward, loyalty_tier, valid_from, valid_to, "
                  "is_current FROM dw.dim_customer ORDER BY customer_sk")


def level_7(c):
    check(7, "11 versions in total, 8 current",
          lambda: c.one("SELECT COUNT(*), COUNT(*) FILTER (WHERE is_current) FROM dw.dim_customer") == (11, 8),
          "Which customers changed a Type 2 attribute? Which are new? Which changed only the name?")
    check(7, "each customer has exactly one current version",
          lambda: c.one("SELECT COUNT(*) FROM (SELECT customer_id FROM dw.dim_customer "
                        "GROUP BY customer_id HAVING COUNT(*) FILTER (WHERE is_current) <> 1) x") == 0,
          "When you close the old version, set is_current = FALSE too.")
    check(7, "Kenji (2): Shinjuku until 2026-12-01, then Setagaya",
          lambda: c.rows("SELECT ward, valid_from::text, valid_to::text, is_current FROM dw.dim_customer "
                         "WHERE customer_id = 2 ORDER BY valid_from") ==
          [("Shinjuku", "2026-11-01", "2026-12-01", False), ("Setagaya", "2026-12-01", "9999-12-31", True)],
          "Close the old row (valid_to = change date) and insert a new one starting that same day.")
    check(7, "Ren (6): one new version, even though two attributes changed",
          lambda: c.one("SELECT COUNT(*) FROM dw.dim_customer WHERE customer_id = 6") == 2,
          "A change is detected per customer, not per column.")
    check(7, "Hiroshi (4): name fixed on every version, no new version",
          lambda: c.rows("SELECT name FROM dw.dim_customer WHERE customer_id = 4") == [("Hiroshi Takahashi",)],
          "name is Type 1: overwrite it everywhere. A name typo is not a 'change in history'.")
    check(7, "Sora (7), missing from the new snapshot, is kept and still current",
          lambda: c.one("SELECT is_current FROM dw.dim_customer WHERE customer_id = 7") is True,
          "Never delete dimension rows: facts point at them. (Question 7 in ANSWERS.md.)")
    check(7, "Hana (8), a new customer, starts on 2026-12-01",
          lambda: c.one("SELECT valid_from::text, is_current FROM dw.dim_customer WHERE customer_id = 8")
          == ("2026-12-01", True),
          "New customers in the snapshot get a first version.")
    check(7, "versions don't overlap and leave no gaps",
          lambda: c.one(
              "SELECT COUNT(*) FROM (SELECT valid_to, LEAD(valid_from) OVER "
              "(PARTITION BY customer_id ORDER BY valid_from) AS next_from FROM dw.dim_customer) x "
              "WHERE next_from IS NOT NULL AND next_from <> valid_to") == 0,
          "One version's valid_to should equal the next version's valid_from (window functions!).")

    path = SQL_FOLDER / "07_customer_scd2.sql"
    def idempotent():
        before = snapshot(c)
        after = None
        with c.conn.transaction():   # rolled back: the check leaves your data as it was
            c.conn.execute(path.read_text(encoding="utf-8"))
            after = snapshot(c)
            raise psycopg.Rollback()
        return before == after
    if path.exists():
        check(7, "running your SCD2 script a second time changes nothing (idempotent)",
              idempotent,
              "Only act on real differences. Running a pipeline twice must not create duplicates.")


def level_8(c):
    check(8, "59 orders in total, revenue 72,900 yen",
          lambda: c.one("SELECT COUNT(*), SUM(revenue) FROM dw.fact_sales") == (59, 72900),
          "Load src.orders_batch2. Did you check that all 19 rows arrived?")
    check(8, "late order 1059 (dated 2026-11-28) uses Kenji's Shinjuku version",
          lambda: c.one("SELECT cu.ward FROM dw.fact_sales f JOIN dw.dim_customer cu "
                        "ON cu.customer_sk = f.customer_sk WHERE f.order_id = 1059") == "Shinjuku",
          "Look at order 1059's date. Is 'is_current = TRUE' the right lookup?")
    check(8, "December Tonkotsu sold at 1,200 yen, November at 1,100",
          lambda: c.rows("SELECT DISTINCT d.month, f.unit_price FROM dw.fact_sales f "
                         "JOIN dw.dim_date d USING (date_key) JOIN dw.dim_menu_item m USING (item_sk) "
                         "WHERE m.item_id = 1 ORDER BY 1") == [(11, 1100), (12, 1200)],
          "Take unit_price from the order, not from the menu.")
    validity_check(c, 8)


def level_9(c):
    def view(name, expected):
        return check(9, f"{name}",
                     lambda: sorted((r[0], int(r[1])) for r in c.rows(f"SELECT * FROM {name}")) == expected,
                     "Compare with the expected values in TASKS.md. Which customer version are you joining to?")
    view("dw.v_revenue_by_ward_historical",
         [("Meguro", 19950), ("Setagaya", 13600), ("Shibuya", 14600), ("Shinjuku", 24750)])
    view("dw.v_revenue_by_ward_current",
         [("Meguro", 19950), ("Setagaya", 15800), ("Shibuya", 22250), ("Shinjuku", 14900)])
    check(9, "dw.v_revenue_by_tier_month",
          lambda: sorted((int(r[0]), int(r[1]), r[2], int(r[3])) for r in
                         c.rows("SELECT year, month, loyalty_tier, revenue FROM dw.v_revenue_by_tier_month")) ==
          [(2026, 11, "Bronze", 25650), (2026, 11, "Gold", 4800), (2026, 11, "Silver", 17500),
           (2026, 12, "Bronze", 12700), (2026, 12, "Gold", 4800), (2026, 12, "Silver", 7450)],
          "Tier at the time of sale. Aiko was Bronze in November and Silver in December.")


LEVELS = {2: level_2, 3: level_3, 4: level_4, 5: level_5, 6: level_6, 7: level_7, 8: level_8, 9: level_9}


def main():
    wanted = [int(a) for a in sys.argv[1:]] or list(LEVELS)
    with psycopg.connect(DATABASE_URL, autocommit=True) as conn:
        c = Checker(conn)
        for level in wanted:
            print(f"\nLevel {level}")
            LEVELS[level](c)
    passed = sum(ok for _, ok in results)
    print(f"\n{passed}/{len(results)} checks passed.")
    sys.exit(0 if passed == len(results) else 1)


if __name__ == "__main__":
    main()

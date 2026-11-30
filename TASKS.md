# Ramen Warehouse: star schema + SCD challenge

A Tokyo ramen chain wants a small data warehouse. Its app gives you raw tables: customers, menu items and orders. You'll turn them into a **star schema** and keep customer history with **SCD Type 2**, then answer questions that are only answerable *because* you kept history.

Time: about 2–3 hours. Do the levels in order. `check.py` tells you when a level is done.

```
                 dim_date
                    |
dim_customer --- fact_sales --- dim_menu_item
  (SCD 2)                          (SCD 1)
```

## Setup (Level 0)

From this folder, in PowerShell:

```powershell
docker compose up -d                       # starts Postgres on port 5433 and loads the source data
py -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python run.py --rebuild                    # creates the empty dw schema
python check.py                            # everything fails: that's your starting point
```

Explore the source data before writing anything:

```powershell
docker compose exec db psql -U warehouse -d warehouse
```

Then, at the `psql` prompt: `\dt src.*` lists the tables, `\d src.orders_batch1` shows a table's columns, `\q` quits. Read every source table. Compare the two customer snapshots and the two menu snapshots row by row.

**Rules of the game**
- You write SQL in the files in `sql/`. Each file holds one level.
- Run a file with `python run.py sql/02_dim_date.sql`. Each file runs in one transaction, so don't write `BEGIN`/`COMMIT`.
- Check with `python check.py 2` (one level) or `python check.py` (all).
- Messed up? `python run.py --rebuild` drops everything you built and replays all your files in order. A pipeline that rebuilds from scratch with one command is a good pipeline.
- **Make every file safe to run twice.** Running it again must not create duplicates. Level 7's checker tests this for real.
- Table and column names must match the comments at the top of each file.
- `solutions/` holds the answers. Open a file only after its level passes, to compare.

## Level 1: design on paper (20 min)

Before any SQL, answer questions 1–5 in `ANSWERS.md`. Sketch the star: which table is the fact, what is its grain, which dimensions does it point to, and which columns are keys, attributes and measures?

## Level 2: `dim_date` (15 min)

Build a date dimension for 2026-11-01 to 2026-12-31: one row per day.

<details><summary>Hint</summary>

`generate_series(start, end, INTERVAL '1 day')` produces one row per day. For "safe to run twice", look up `CREATE TABLE IF NOT EXISTS` and `INSERT ... ON CONFLICT DO NOTHING`.
</details>

## Level 3: `dim_menu_item`, SCD Type 1 (10 min)

Load the November menu. Give the dimension its own **surrogate key** (`item_sk`), separate from the source's `item_id`.

## Level 4: `dim_customer`, SCD Type 2 structure (15 min)

Create the table with validity columns and load the November customers. Conventions for this project:
- `valid_from` is **inclusive**, `valid_to` is **exclusive**.
- The current version has `valid_to = '9999-12-31'` and `is_current = TRUE`.
- November's snapshot is valid from `2026-11-01`.

Think: which constraint would stop two versions of the same customer starting on the same day?

## Level 5: `fact_sales` + November orders (20 min)

Create the fact table and load `src.orders_batch1`. Each order needs the **surrogate keys** of its date, its menu item, and the customer version that was valid **on the order date**.

<details><summary>Hint</summary>

Right now each customer has only one version, so a plain join on `customer_id` would *seem* to work. Write the point-in-time join anyway: `order_date >= valid_from AND order_date < valid_to`. Level 8 will punish the shortcut.
</details>

## Level 6: menu changes, SCD Type 1 (10 min)

Apply `src.menu_items_2026_12_01`. Two things changed in the menu. One belongs in this dimension and one doesn't (question 4).

## Level 7: customer changes, SCD Type 2 (40 min, the main event)

Apply `src.customers_2026_12_01`, effective `2026-12-01`. Find every difference from November first, by hand or with a query. You should find:
- one customer who **moved** (ward);
- one who was **upgraded** (tier);
- one who changed **ward and tier at once**: they get *one* new version, not two;
- one **name typo fixed** (Type 1: overwrite every version, no new version);
- one **new** customer;
- one customer **missing** from the snapshot (question 7).

Expected result: **11 versions, 8 current**.

<details><summary>Hint 1: the order of operations</summary>

Three statements, in this order: (1) overwrite Type 1 attributes, (2) close the current version of customers whose Type 2 attributes changed, (3) insert a new current version for every snapshot customer who no longer has a current row. Why does step 3 also handle brand-new customers?
</details>

<details><summary>Hint 2: comparing several columns at once</summary>

`(a, b) IS DISTINCT FROM (x, y)` compares tuples and treats NULLs sensibly. Why is `<>` riskier?
</details>

## Level 8: December orders (15 min)

Load `src.orders_batch2`. Read the whole batch first: one row is not what it seems.

## Level 9: answer the business (20 min)

Create three views (column names in `sql/09_views.sql`). Expected results:

| Ward | Historical (ward at time of sale) | Current (customer's ward now) |
|---|---|---|
| Meguro | 19,950 | 19,950 |
| Setagaya | 13,600 | 15,800 |
| Shibuya | 14,600 | 22,250 |
| Shinjuku | 24,750 | 14,900 |

Tier by month (tier at time of sale): November Bronze 25,650 / Silver 17,500 / Gold 4,800; December Bronze 12,700 / Silver 7,450 / Gold 4,800.

Then answer questions 8–10 in `ANSWERS.md`.

## Done? Explain it (questions 11–12)

If you can answer every question in `ANSWERS.md` out loud in two minutes each, you can handle the star schema and SCD part of a data engineering interview.

## Bonus (no checker)

1. **`MERGE`:** rewrite Level 7 with Postgres's `MERGE` statement. What can't a single `MERGE` do in SCD2, and how do people work around it?
2. **Type 3:** add a `previous_ward` column to the customer dimension. When is Type 3 enough, and when is it not?
3. **Index:** which index speeds up the point-in-time lookup in Levels 5 and 8? Create it and compare `EXPLAIN ANALYZE` before and after (with this little data the difference is tiny; the plan change is what matters).
4. **dbt:** read the dbt docs page on *snapshots*. Map `dbt_valid_from`, `dbt_valid_to` and the `check` strategy to what you built by hand. You'll use this in your flagship project.

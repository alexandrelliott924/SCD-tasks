# Answer key (compare after writing your own)

**1.** One row = one order of one menu item by one customer on one day. `fact_sales` keeps the same grain, one row per order. Always state the grain first: it decides which measures can be added up and which dimensions fit.

**2.** Measures: `quantity`, `revenue` (and `unit_price`, which you average rather than sum). Attributes: date parts, customer name/ward/tier, item name/category. `order_id` stays in the fact as a *degenerate dimension*: an identifier with no table of its own.

**3.** (a) A surrogate key identifies a **version**, not a customer: Kenji has two rows, so `customer_id` can't say which one a sale belongs to. (b) It shields the warehouse from the source: if the app recycles or renumbers IDs, or you merge two source systems with clashing IDs, the warehouse keys don't change. Integer keys are also small and fast to join.

**4.** The price someone paid is a fact about the *sale*, fixed at that moment. If price lived in a Type 1 dimension, the December update would overwrite it to 1,200 and November's Tonkotsu revenue, computed as quantity × dimension price, would silently grow. The menu's *list price* could be a dimension attribute; the *charged price* is a measure.

**5.** Business questions group by weekday, weekend, month, holiday or fiscal period. A date dimension computes those once, consistently, instead of in every query. It can also hold things a `DATE` can't compute, like Japanese public holidays or "Golden Week". The `YYYYMMDD` integer key is readable and sorts correctly.

**6.** A name typo fix corrects an error: history was never really "Takahasi", so overwrite. A move is a real change, and sales before the move should stay attributed to the old ward. You'd make name Type 2 if a legal or audit need requires showing exactly what the record said at the time, for example the name printed on an invoice.

**7.** The customer may have deleted their account, been merged into another record, or the extract may simply be incomplete (a bug!). Deleting the row would break the facts that point to it, or force you to delete history. Instead, keep it. If the source confirms a deletion, close the version and record it with an `is_deleted` flag or a `deleted_at` date. Never infer a deletion from a single snapshot without checking.

**8.** With `NULL`, every lookup needs `(valid_to IS NULL OR order_date < valid_to)`, because `order_date < NULL` is NULL (not true), so the current version silently matches nothing. A far-future date keeps one simple condition, and plays well with `BETWEEN` and indexes.

**9.** Order 1059 happened on 28 November, before Kenji moved, but arrived in the December batch. A lookup on `is_current` would give it his Setagaya version. Totals would still balance (same revenue, same row count), so nobody would notice: only the ward attribution would be wrong. Point-in-time joins on the *event date* are correct for any arrival order.

**10.** Ren (Setagaya → Shibuya) and Kenji (Shinjuku → Setagaya) moved. "Current" re-attributes all their past spending to where they live now, so Shibuya gains Ren's November orders. Shinjuku marketing in November → **historical** (where customers were when they bought). Next shop location → **current** (where your spenders live today).

**11.** Type 0: never changes (e.g. original signup date). Type 1: overwrite, no history. Type 2: new row per change, with validity dates. Type 3: one extra column for the previous value, so limited history. Type 4: history moved to a separate history table. Type 6: Types 1+2+3 combined, i.e. Type 2 rows that also carry a "current value" column overwritten on every version.

**12.** A warehouse is read-heavy and loaded by controlled batch jobs: fewer joins make queries simpler and faster, and the pipeline guarantees consistency. An app database takes many small concurrent writes: duplicated values there can drift out of sync (update anomalies), so it normalizes and keeps each fact in one place.

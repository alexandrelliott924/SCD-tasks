# Your answers

Write two to five sentences each. Interviewers ask exactly these questions.

## Design (Level 1)

**1. Grain.** What is the grain of `src.orders_batch1`, that is, what does one row represent? What will be the grain of `fact_sales`?

**2. The star.** Which columns are measures (numbers you add up)? Which are dimension attributes (things you filter and group by)? Draw the star.

**3. Surrogate keys.** Why does the fact table store `customer_sk` rather than `customer_id`? Give two reasons.

**4. Price.** Tonkotsu Ramen goes from 1,100 to 1,200 yen in December. Why does `unit_price` belong in the fact table rather than in `dim_menu_item`? What would November's revenue look like if price were a Type 1 attribute of the dimension?

**5. Date dimension.** Why have a whole `dim_date` table with an integer key, rather than just a `DATE` column in the fact table?

## SCD (Levels 6–7)

**6. Type 1 vs Type 2.** `name` is Type 1 but `ward` is Type 2. Give a business reason for each. When might you make `name` Type 2 after all?

**7. The missing customer.** Sora (7) is absent from the December snapshot. What could that mean in the source system? Why don't you delete Sora from the dimension? What would you add to the dimension to record it?

**8. Open end.** Why `valid_to = '9999-12-31'` rather than `NULL` for the current version? Try writing the point-in-time join with `NULL` and see what changes.

## Using history (Levels 8–9)

**9. Late-arriving facts.** What was special about order 1059? What would `JOIN ... AND is_current` have done to it, and why would nobody notice?

**10. Two views, two questions.** Shibuya earns 14,600 yen "historically" but 22,250 yen "currently". Explain the difference. Which view answers "how did our Shinjuku marketing do in November?", and which answers "where do our customers live now, for the next shop opening?"

## Interview round

**11.** One sentence each: SCD Type 0, 1, 2 and 3. (Bonus: what do people mean by Type 4 and Type 6?)

**12.** A star schema is denormalized: `dim_customer` repeats the ward name on every row instead of pointing to a `wards` table. Why is that fine in a warehouse, but a bad idea in the app's own database?

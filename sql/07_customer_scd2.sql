-- Level 7: apply src.customers_2026_12_01 to dw.dim_customer
-- Changes are effective from 2026-12-01.
--   - Type 1 change (name)          -> overwrite on every version
--   - Type 2 change (ward or tier)  -> close the current version, insert a new one
--   - New customer                  -> insert a first version
--   - Customer missing from snapshot -> think about it (see ANSWERS.md, question 7)
-- Running this file twice must change nothing the second time.


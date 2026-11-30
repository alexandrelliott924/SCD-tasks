-- Level 7 solution: apply the 2026-12-01 customer snapshot
-- Order matters: Type 1 first, then close changed versions, then insert new versions.

-- 1) Type 1: overwrite name on EVERY version of the customer (history is corrected)
UPDATE dw.dim_customer c
SET name = s.name
FROM src.customers_2026_12_01 s
WHERE c.customer_id = s.customer_id
  AND c.name IS DISTINCT FROM s.name;

-- 2) Type 2: close the current version when a tracked attribute changed
UPDATE dw.dim_customer c
SET valid_to   = DATE '2026-12-01',
    is_current = FALSE
FROM src.customers_2026_12_01 s
WHERE c.customer_id = s.customer_id
  AND c.is_current
  AND (c.ward, c.loyalty_tier) IS DISTINCT FROM (s.ward, s.loyalty_tier);

-- 3) Insert a new current version for changed customers (they no longer have a
--    current row) AND for brand-new customers (they never had one).
INSERT INTO dw.dim_customer (customer_id, name, ward, loyalty_tier, valid_from)
SELECT s.customer_id, s.name, s.ward, s.loyalty_tier, DATE '2026-12-01'
FROM src.customers_2026_12_01 s
WHERE NOT EXISTS (
    SELECT 1 FROM dw.dim_customer c
    WHERE c.customer_id = s.customer_id AND c.is_current
);

-- Customer 7 is missing from the snapshot: we do nothing. A dimension row is
-- never deleted, because facts still point at it.

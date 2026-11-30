-- Level 8 solution: December load (same lookup logic as level 5)
-- Order 1059 is dated 2026-11-28 but arrived in this batch (a late-arriving fact).
-- The point-in-time join gives it Kenji's Shinjuku version, not his current one.
INSERT INTO dw.fact_sales
SELECT
    o.order_id,
    d.date_key,
    c.customer_sk,
    m.item_sk,
    o.quantity,
    o.unit_price,
    o.quantity * o.unit_price
FROM src.orders_batch2 o
JOIN dw.dim_date d       ON d.full_date = o.order_date
JOIN dw.dim_customer c   ON c.customer_id = o.customer_id
                        AND o.order_date >= c.valid_from
                        AND o.order_date <  c.valid_to
JOIN dw.dim_menu_item m  ON m.item_id = o.item_id
ON CONFLICT (order_id) DO NOTHING;

-- Level 5 solution: fact table + November load
CREATE TABLE IF NOT EXISTS dw.fact_sales (
    order_id     INT PRIMARY KEY,                -- degenerate dimension
    date_key     INT NOT NULL REFERENCES dw.dim_date (date_key),
    customer_sk  INT NOT NULL REFERENCES dw.dim_customer (customer_sk),
    item_sk      INT NOT NULL REFERENCES dw.dim_menu_item (item_sk),
    quantity     INT NOT NULL,
    unit_price   INT NOT NULL,
    revenue      INT NOT NULL
);

INSERT INTO dw.fact_sales
SELECT
    o.order_id,
    d.date_key,
    c.customer_sk,
    m.item_sk,
    o.quantity,
    o.unit_price,
    o.quantity * o.unit_price
FROM src.orders_batch1 o
JOIN dw.dim_date d       ON d.full_date = o.order_date
JOIN dw.dim_customer c   ON c.customer_id = o.customer_id
                        AND o.order_date >= c.valid_from
                        AND o.order_date <  c.valid_to     -- point-in-time lookup
JOIN dw.dim_menu_item m  ON m.item_id = o.item_id
ON CONFLICT (order_id) DO NOTHING;

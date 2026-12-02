-- Level 5: dw.fact_sales + load src.orders_batch1 (November)
-- Grain: one row per order.
-- Required columns:
--   order_id     the order number from the source (a "degenerate dimension")
--   date_key     -> dw.dim_date
--   customer_sk  -> dw.dim_customer: the version valid on the order date
--   item_sk      -> dw.dim_menu_item
--   quantity
--   unit_price   the price actually charged
--   revenue      quantity x unit_price

-- Create fact table
CREATE TABLE IF NOT EXISTS dw.fact_sales (
    order_id INT PRIMARY KEY,
    date_key INT NOT NULL,
    customer_sk INT NOT NULL,
    item_sk INT NOT NULL,
    quantity INT NOT NULL,
    unit_price INT NOT NULL,
    revenue INT NOT NULL,
    FOREIGN KEY (date_key) REFERENCES dw.dim_date (date_key),
    FOREIGN KEY (customer_sk) REFERENCES dw.dim_customer (customer_sk),
    FOREIGN KEY (item_sk) REFERENCES dw.dim_menu_item (item_sk)
);

-- Populate fact table
MERGE INTO dw.fact_sales AS target
USING (
        SELECT
            o.order_id,
            d.date_key,
            c.customer_sk,
            m.item_sk,
            o.quantity,
            o.unit_price,
            o.quantity * o.unit_price AS revenue
        FROM src.orders_batch1 AS o
        JOIN dw.dim_customer AS c
            ON c.customer_id = o.customer_id
            AND c.valid_from <= o.order_date
            AND c.valid_to > o.order_date
        JOIN dw.dim_menu_item AS m
            ON m.item_id = o.item_id
        JOIN dw.dim_date AS d
            ON d.full_date = o.order_date
    ) AS src
ON target.order_id = src.order_id
WHEN NOT MATCHED
    THEN
        INSERT (
            order_id,
            date_key,
            customer_sk,
            item_sk,
            quantity,
            unit_price,
            revenue
        ) VALUES ( 
            src.order_id,
            src.date_key,
            src.customer_sk,
            src.item_sk,
            src.quantity,
            src.unit_price,
            src.revenue
        );
        

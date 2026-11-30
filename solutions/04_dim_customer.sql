-- Level 4 solution: customer dimension (SCD Type 2 structure + initial load)
CREATE TABLE IF NOT EXISTS dw.dim_customer (
    customer_sk   SERIAL PRIMARY KEY,
    customer_id   INT  NOT NULL,                 -- NOT unique: one row per version
    name          TEXT NOT NULL,                 -- Type 1 attribute
    ward          TEXT NOT NULL,                 -- Type 2 attribute
    loyalty_tier  TEXT NOT NULL,                 -- Type 2 attribute
    valid_from    DATE NOT NULL,                 -- inclusive
    valid_to      DATE NOT NULL DEFAULT '9999-12-31',  -- exclusive
    is_current    BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (customer_id, valid_from)
);

INSERT INTO dw.dim_customer (customer_id, name, ward, loyalty_tier, valid_from)
SELECT customer_id, name, ward, loyalty_tier, DATE '2026-11-01'
FROM src.customers_2026_11_01
ON CONFLICT (customer_id, valid_from) DO NOTHING;

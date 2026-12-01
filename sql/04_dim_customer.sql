-- Level 4: dw.dim_customer (SCD Type 2 structure + initial load)
-- Load src.customers_2026_11_01, every version valid from 2026-11-01.
-- Required columns:
--   customer_sk   surrogate key, one per VERSION
--   customer_id   natural key (repeats across versions)
--   name          Type 1 attribute (overwrite)
--   ward          Type 2 attribute (keep history)
--   loyalty_tier  Type 2 attribute (keep history)
--   valid_from    DATE, inclusive
--   valid_to      DATE, exclusive; '9999-12-31' for the current version
--   is_current    BOOLEAN

-- Create table with constraints
CREATE TABLE IF NOT EXISTS dw.dim_customer (
    customer_sk INT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    customer_id INT NOT NULL,
    name TEXT NOT NULL,
    ward TEXT NOT NULL,
    loyalty_tier TEXT NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL,
    is_current BOOLEAN NOT NULL,
    UNIQUE (customer_id, valid_from)
);

-- "Terminate" existing customer if exists
MERGE INTO dw.dim_customer AS target
USING (
    SELECT *,
    DATE '2026-11-01' AS valid_from
    FROM src.customers_2026_11_01
) AS src
ON target.customer_id = src.customer_id
    AND target.valid_from < src.valid_from
    AND target.valid_to = '9999-12-31'::date
WHEN MATCHED
    AND (target.ward, target.loyalty_tier) IS DISTINCT FROM (src.ward, src.loyalty_tier)
THEN
    UPDATE SET
    valid_to = src.valid_from,
    is_current = FALSE;

-- Create "new" customers
MERGE INTO dw.dim_customer AS target
USING (
    SELECT *,
    DATE '2026-11-01' AS valid_from
    FROM src.customers_2026_11_01
) AS src
ON target.customer_id = src.customer_id
    AND target.valid_to = '9999-12-31'::date
WHEN MATCHED 
    AND target.name IS DISTINCT FROM src.name
THEN UPDATE SET
    name = src.name
WHEN NOT MATCHED THEN
    INSERT (
        customer_id,
        name,
        ward,
        loyalty_tier,
        valid_from,
        valid_to,
        is_current
    ) VALUES (
        src.customer_id,
        src.name,
        src.ward,
        src.loyalty_tier,
        src.valid_from,
        '9999-12-31'::date,
        TRUE
    );
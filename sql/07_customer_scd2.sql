-- Level 7: apply src.customers_2026_12_01 to dw.dim_customer
-- Changes are effective from 2026-12-01.
--   - Type 1 change (name)          -> overwrite on every version
--   - Type 2 change (ward or tier)  -> close the current version, insert a new one
--   - New customer                  -> insert a first version
--   - Customer missing from snapshot -> think about it (see ANSWERS.md, question 7)
-- Running this file twice must change nothing the second time.

-- Create table with constraints (in case doesn't exist)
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

-- Overwrite Type 1 attributes
MERGE INTO dw.dim_customer AS target
USING src.customers_2026_12_01 AS src
ON target.customer_id = src.customer_id
WHEN MATCHED 
    AND target.name IS DISTINCT FROM src.name
THEN UPDATE SET
    name = src.name;

-- Close current Type 2 attributes that changed
MERGE INTO dw.dim_customer AS target
USING (
    SELECT
        DATE '2026-12-01' AS valid_from,
        *
    FROM src.customers_2026_12_01
) AS src
ON target.customer_id = src.customer_id
    AND target.valid_from < src.valid_from
    AND target.valid_to = '9999-12-31'::date
WHEN MATCHED
    AND (target.ward, target.loyalty_tier) IS DISTINCT FROM (src.ward, src.loyalty_tier)
THEN UPDATE SET
    valid_to = src.valid_from,
    is_current = FALSE;

-- Create New rows for changed type 2 attributes & brand new customers
MERGE INTO dw.dim_customer AS target
USING (
    SELECT
        DATE '2026-12-01' AS valid_from,
        *
    FROM src.customers_2026_12_01
) AS src
ON target.customer_id = src.customer_id
    AND target.valid_to = '9999-12-31'::date
WHEN NOT MATCHED
THEN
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
    
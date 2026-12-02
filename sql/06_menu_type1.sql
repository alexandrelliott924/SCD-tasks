-- Level 6: apply src.menu_items_2026_12_01 to dw.dim_menu_item (SCD Type 1)
-- Compare the two menu snapshots first. What changed? Which change matters here?

-- Create Dimension Table
CREATE TABLE IF NOT EXISTS dw.dim_menu_item (
    item_sk INT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    item_id INT NOT NULL UNIQUE,
    item_name TEXT NOT NULL,
    category TEXT NOT NULL
);

-- Populate with December menu (same as Task 3, only the src file changes)
MERGE INTO dw.dim_menu_item AS target
USING src.menu_items_2026_12_01 AS src
ON target.item_id = src.item_id
WHEN MATCHED 
AND (target.item_name, target.category) IS DISTINCT FROM (src.item_name, src.category) 
THEN
    UPDATE SET
        item_name = src.item_name,
        category = src.category
WHEN NOT MATCHED THEN
    INSERT (
        item_id,
        item_name,
        category
    ) VALUES (
        src.item_id,
        src.item_name,
        src.category
    );
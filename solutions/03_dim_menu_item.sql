-- Level 3 solution: menu item dimension (SCD Type 1)
-- Price is NOT stored here: the price actually charged lives in the fact table.
CREATE TABLE IF NOT EXISTS dw.dim_menu_item (
    item_sk    SERIAL PRIMARY KEY,     -- surrogate key
    item_id    INT  NOT NULL UNIQUE,   -- natural (business) key from the source
    item_name  TEXT NOT NULL,
    category   TEXT NOT NULL
);

INSERT INTO dw.dim_menu_item (item_id, item_name, category)
SELECT item_id, item_name, category
FROM src.menu_items_2026_11_01
ON CONFLICT (item_id) DO NOTHING;

-- Level 6 solution: apply the 2026-12-01 menu snapshot (SCD Type 1 = overwrite)
UPDATE dw.dim_menu_item m
SET item_name = s.item_name,
    category  = s.category
FROM src.menu_items_2026_12_01 s
WHERE m.item_id = s.item_id
  AND (m.item_name, m.category) IS DISTINCT FROM (s.item_name, s.category);

-- New menu items (none this time, but a real pipeline must handle them)
INSERT INTO dw.dim_menu_item (item_id, item_name, category)
SELECT item_id, item_name, category
FROM src.menu_items_2026_12_01
ON CONFLICT (item_id) DO NOTHING;

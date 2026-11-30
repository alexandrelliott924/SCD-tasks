-- Source data for the Ramen Warehouse project.
-- Docker runs this file automatically, but ONLY the first time the database
-- volume is created (empty data folder). Remember the Docker challenge?

CREATE SCHEMA src;

-- ===================================================================
-- BATCH 1: extracted from the shop's app on 2026-12-01 (covers November)
-- ===================================================================

-- Customer table as it looked on 2026-11-01. In this project, treat this
-- snapshot as valid from 2026-11-01.
CREATE TABLE src.customers_2026_11_01 (
    customer_id   INT PRIMARY KEY,
    name          TEXT NOT NULL,
    ward          TEXT NOT NULL,      -- Tokyo ward the customer lives in
    loyalty_tier  TEXT NOT NULL       -- Bronze / Silver / Gold
);
INSERT INTO src.customers_2026_11_01 VALUES
  (1, 'Yuki Tanaka',       'Shibuya',  'Bronze'),
  (2, 'Kenji Sato',        'Shinjuku', 'Silver'),
  (3, 'Aiko Suzuki',       'Shibuya',  'Bronze'),
  (4, 'Hiroshi Takahasi',  'Meguro',   'Gold'),
  (5, 'Mei Watanabe',      'Shinjuku', 'Bronze'),
  (6, 'Ren Ito',           'Setagaya', 'Silver'),
  (7, 'Sora Yamamoto',     'Meguro',   'Bronze');

CREATE TABLE src.menu_items_2026_11_01 (
    item_id    INT PRIMARY KEY,
    item_name  TEXT NOT NULL,
    category   TEXT NOT NULL,
    price      INT  NOT NULL          -- current menu price in yen
);
INSERT INTO src.menu_items_2026_11_01 VALUES
  (1, 'Tonkotsu Ramen', 'Ramen', 1100),
  (2, 'Shoyu Ramen',    'Ramen',  950),
  (3, 'Miso Ramen',     'Ramen', 1050),
  (4, 'Gyoza (6 pcs)',  'Side',   450),
  (5, 'Karage',         'Side',   500),
  (6, 'Ramune',         'Drink',  250);

-- One row per order (each order is a single menu item, to keep it simple).
CREATE TABLE src.orders_batch1 (
    order_id     INT PRIMARY KEY,
    order_date   DATE NOT NULL,
    customer_id  INT  NOT NULL,
    item_id      INT  NOT NULL,
    quantity     INT  NOT NULL,
    unit_price   INT  NOT NULL        -- price actually charged, in yen
);
INSERT INTO src.orders_batch1 VALUES
  (1001, DATE '2026-11-01', 3, 2, 1, 950),
  (1002, DATE '2026-11-01', 3, 2, 2, 950),
  (1003, DATE '2026-11-01', 5, 1, 1, 1100),
  (1004, DATE '2026-11-01', 5, 2, 1, 950),
  (1005, DATE '2026-11-02', 5, 2, 1, 950),
  (1006, DATE '2026-11-03', 5, 4, 2, 450),
  (1007, DATE '2026-11-03', 2, 4, 3, 450),
  (1008, DATE '2026-11-03', 3, 4, 2, 450),
  (1009, DATE '2026-11-05', 3, 5, 1, 500),
  (1010, DATE '2026-11-06', 6, 1, 2, 1100),
  (1011, DATE '2026-11-06', 4, 3, 2, 1050),
  (1012, DATE '2026-11-07', 7, 6, 2, 250),
  (1013, DATE '2026-11-08', 2, 4, 1, 450),
  (1014, DATE '2026-11-09', 7, 5, 1, 500),
  (1015, DATE '2026-11-09', 3, 4, 1, 450),
  (1016, DATE '2026-11-09', 2, 5, 1, 500),
  (1017, DATE '2026-11-10', 2, 1, 1, 1100),
  (1018, DATE '2026-11-10', 5, 1, 2, 1100),
  (1019, DATE '2026-11-12', 1, 6, 2, 250),
  (1020, DATE '2026-11-13', 7, 3, 3, 1050),
  (1021, DATE '2026-11-13', 2, 6, 1, 250),
  (1022, DATE '2026-11-15', 7, 4, 1, 450),
  (1023, DATE '2026-11-15', 6, 1, 1, 1100),
  (1024, DATE '2026-11-18', 1, 3, 1, 1050),
  (1025, DATE '2026-11-18', 5, 6, 1, 250),
  (1026, DATE '2026-11-18', 4, 4, 3, 450),
  (1027, DATE '2026-11-19', 4, 1, 1, 1100),
  (1028, DATE '2026-11-20', 6, 2, 3, 950),
  (1029, DATE '2026-11-20', 7, 1, 1, 1100),
  (1030, DATE '2026-11-21', 4, 6, 1, 250),
  (1031, DATE '2026-11-21', 1, 3, 1, 1050),
  (1032, DATE '2026-11-24', 6, 5, 3, 500),
  (1033, DATE '2026-11-24', 1, 6, 2, 250),
  (1034, DATE '2026-11-25', 2, 3, 2, 1050),
  (1035, DATE '2026-11-25', 1, 4, 1, 450),
  (1036, DATE '2026-11-26', 1, 6, 2, 250),
  (1037, DATE '2026-11-26', 5, 6, 3, 250),
  (1038, DATE '2026-11-26', 2, 3, 3, 1050),
  (1039, DATE '2026-11-27', 5, 2, 1, 950),
  (1040, DATE '2026-11-29', 7, 3, 3, 1050);

-- ===================================================================
-- BATCH 2: extracted on 2026-12-08 (covers 1-7 December)
-- ===================================================================

-- Customer table as it looked on 2026-12-01. Changes since November are
-- effective from 2026-12-01.
CREATE TABLE src.customers_2026_12_01 (LIKE src.customers_2026_11_01 INCLUDING ALL);
INSERT INTO src.customers_2026_12_01 VALUES
  (1, 'Yuki Tanaka',       'Shibuya',  'Bronze'),
  (2, 'Kenji Sato',        'Setagaya', 'Silver'),
  (3, 'Aiko Suzuki',       'Shibuya',  'Silver'),
  (4, 'Hiroshi Takahashi', 'Meguro',   'Gold'),
  (5, 'Mei Watanabe',      'Shinjuku', 'Bronze'),
  (6, 'Ren Ito',           'Shibuya',  'Gold'),
  (8, 'Hana Kobayashi',    'Meguro',   'Bronze');

CREATE TABLE src.menu_items_2026_12_01 (LIKE src.menu_items_2026_11_01 INCLUDING ALL);
INSERT INTO src.menu_items_2026_12_01 VALUES
  (1, 'Tonkotsu Ramen', 'Ramen', 1200),
  (2, 'Shoyu Ramen',    'Ramen',  950),
  (3, 'Miso Ramen',     'Ramen', 1050),
  (4, 'Gyoza (6 pcs)',  'Side',   450),
  (5, 'Karaage',        'Side',   500),
  (6, 'Ramune',         'Drink',  250);

CREATE TABLE src.orders_batch2 (LIKE src.orders_batch1 INCLUDING ALL);
INSERT INTO src.orders_batch2 VALUES
  (1041, DATE '2026-12-01', 2, 1, 1, 1200),
  (1042, DATE '2026-12-01', 6, 4, 1, 450),
  (1043, DATE '2026-12-01', 2, 1, 2, 1200),
  (1044, DATE '2026-12-01', 2, 4, 1, 450),
  (1045, DATE '2026-12-01', 5, 5, 2, 500),
  (1046, DATE '2026-12-02', 5, 3, 1, 1050),
  (1047, DATE '2026-12-02', 5, 2, 3, 950),
  (1048, DATE '2026-12-02', 8, 5, 3, 500),
  (1049, DATE '2026-12-03', 2, 2, 2, 950),
  (1050, DATE '2026-12-03', 5, 4, 1, 450),
  (1051, DATE '2026-12-03', 1, 2, 1, 950),
  (1052, DATE '2026-12-04', 1, 3, 1, 1050),
  (1053, DATE '2026-12-05', 8, 4, 1, 450),
  (1054, DATE '2026-12-05', 5, 5, 3, 500),
  (1055, DATE '2026-12-06', 3, 5, 3, 500),
  (1056, DATE '2026-12-06', 1, 2, 2, 950),
  (1057, DATE '2026-12-07', 4, 1, 1, 1200),
  (1058, DATE '2026-12-07', 4, 3, 3, 1050),
  (1059, DATE '2026-11-28', 2, 2, 1, 950);

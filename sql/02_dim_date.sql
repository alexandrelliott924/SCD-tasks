-- Level 2: dw.dim_date
-- One row per day from 2026-11-01 to 2026-12-31.
-- Required columns (names must match exactly):
--   date_key     INT, primary key, like 20261101
--   full_date    DATE
--   day_of_week  INT, ISO numbering: 1 = Monday ... 7 = Sunday
--   day_name     TEXT, like 'Saturday'
--   month        INT
--   year         INT
--   is_weekend   BOOLEAN
--
-- Write your SQL below. Make it safe to run twice.

-- Create Dimension Table
CREATE TABLE IF NOT EXISTS dw.dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    day_of_week INT NOT NULL,
    day_name TEXT NOT NULL,
    month INT NOT NULL,
    year INT NOT NULL,
    is_weekend BOOLEAN NOT NULL
);

-- Populate dates from 2026-11-01 to 2026-12-31
MERGE INTO dw.dim_date AS target
USING (
    SELECT d::date AS full_date
    FROM GENERATE_SERIES(DATE '2026-11-01', DATE '2026-12-31', INTERVAL '1 day') AS d
) AS date_list
ON target.date_key = to_char(date_list.full_date, 'YYYYMMDD')::integer
WHEN NOT MATCHED THEN
    INSERT (
        date_key, 
        full_date, 
        day_of_week, 
        day_name, 
        month, 
        year, 
        is_weekend
    ) VALUES (
        to_char(date_list.full_date, 'YYYYMMDD')::integer,
        date_list.full_date,
        EXTRACT(ISODOW FROM date_list.full_date),
        ('{Monday, Tuesday, Wednesday, Thursday, Friday, Saturday, Sunday}'::text[])[EXTRACT(ISODOW FROM date_list.full_date)],
        EXTRACT(MONTH FROM date_list.full_date),
        EXTRACT(YEAR FROM date_list.full_date),
        EXTRACT(ISODOW FROM date_list.full_date) IN (6, 7)
    );

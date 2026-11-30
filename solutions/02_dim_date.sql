-- Level 2 solution: date dimension
CREATE TABLE IF NOT EXISTS dw.dim_date (
    date_key     INT PRIMARY KEY,          -- 20261101
    full_date    DATE NOT NULL UNIQUE,
    day_of_week  INT  NOT NULL,            -- ISO: 1 = Monday ... 7 = Sunday
    day_name     TEXT NOT NULL,
    month        INT  NOT NULL,
    year         INT  NOT NULL,
    is_weekend   BOOLEAN NOT NULL
);

INSERT INTO dw.dim_date
SELECT
    TO_CHAR(d, 'YYYYMMDD')::INT,
    d::DATE,
    EXTRACT(ISODOW FROM d)::INT,
    TRIM(TO_CHAR(d, 'Day')),
    EXTRACT(MONTH FROM d)::INT,
    EXTRACT(YEAR FROM d)::INT,
    EXTRACT(ISODOW FROM d) IN (6, 7)
FROM generate_series(DATE '2026-11-01', DATE '2026-12-31', INTERVAL '1 day') AS d
ON CONFLICT (date_key) DO NOTHING;   -- safe to re-run

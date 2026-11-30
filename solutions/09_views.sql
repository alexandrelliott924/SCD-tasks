-- Level 9 solution: the two questions the business asks

-- "Where did revenue come from?": ward at the time of each sale
CREATE OR REPLACE VIEW dw.v_revenue_by_ward_historical AS
SELECT c.ward, SUM(f.revenue) AS revenue
FROM dw.fact_sales f
JOIN dw.dim_customer c ON c.customer_sk = f.customer_sk
GROUP BY c.ward;

-- "Where do the customers who spend live now?": everything re-attributed to
-- each customer's current ward
CREATE OR REPLACE VIEW dw.v_revenue_by_ward_current AS
SELECT cur.ward, SUM(f.revenue) AS revenue
FROM dw.fact_sales f
JOIN dw.dim_customer hist ON hist.customer_sk = f.customer_sk
JOIN dw.dim_customer cur  ON cur.customer_id = hist.customer_id AND cur.is_current
GROUP BY cur.ward;

-- Monthly revenue by loyalty tier at time of sale
CREATE OR REPLACE VIEW dw.v_revenue_by_tier_month AS
SELECT d.year, d.month, c.loyalty_tier, SUM(f.revenue) AS revenue
FROM dw.fact_sales f
JOIN dw.dim_date d     ON d.date_key = f.date_key
JOIN dw.dim_customer c ON c.customer_sk = f.customer_sk
GROUP BY d.year, d.month, c.loyalty_tier;

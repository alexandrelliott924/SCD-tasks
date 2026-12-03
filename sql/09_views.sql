-- Level 9: answer the business's questions with three views
--   dw.v_revenue_by_ward_historical (ward, revenue)  ward at the time of each sale
--   dw.v_revenue_by_ward_current    (ward, revenue)  each customer's CURRENT ward
--   dw.v_revenue_by_tier_month      (year, month, loyalty_tier, revenue)  tier at time of sale


-- View 1: How much revenue came from each ward, based on where customers lived when they bought?
CREATE OR REPLACE VIEW dw.v_revenue_by_ward_historical AS
    SELECT c.ward, SUM(f.revenue) AS revenue
    FROM dw.fact_sales AS f
    JOIN dw.dim_customer AS c ON c.customer_sk = f.customer_sk
    GROUP BY ward;

-- View 2: If we group all past sales by where each customer lives today, which ward is worth the most?
CREATE OR REPLACE VIEW dw.v_revenue_by_ward_current AS
    SELECT cur.ward, SUM(f.revenue) AS revenue
    FROM dw.fact_sales AS f
    JOIN dw.dim_customer AS hist ON hist.customer_sk = f.customer_sk
    JOIN dw.dim_customer AS cur ON cur.customer_id = hist.customer_id
        AND cur.is_current
    GROUP BY cur.ward;
    
-- View 3: How much did each loyalty tier spend each month, based on their tier at the time of sale?
CREATE OR REPLACE VIEW dw.v_revenue_by_tier_month AS
    SELECT
        d.year,
        d.month,
        c.loyalty_tier,
        SUM(f.revenue) AS revenue
    FROM dw.fact_sales AS f
    JOIN dw.dim_customer AS c ON c.customer_sk = f.customer_sk
    JOIN dw.dim_date AS d ON d.date_key = f.date_key
    GROUP BY year, month, loyalty_tier;
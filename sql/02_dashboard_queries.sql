-- One query per dashboard tile.
-- Always sum net_amount_inr. net_amount is in the order's own currency
-- (7 currencies), so adding it up across orders gives a meaningless number.

-- KPI tiles
SELECT
  SUM(net_amount_inr)            AS revenue_inr,
  COUNT(DISTINCT transaction_id) AS orders,
  SUM(quantity)                  AS units
FROM ecommerce.gold.fact_transactions_denorm;

-- Line: monthly revenue
SELECT DATE_TRUNC('MONTH', transaction_date) AS month, SUM(net_amount_inr) AS revenue_inr
FROM ecommerce.gold.fact_transactions_denorm
GROUP BY 1 ORDER BY 1;

-- Bar: revenue by category
SELECT category_name, SUM(net_amount_inr) AS revenue_inr
FROM ecommerce.gold.fact_transactions_denorm
GROUP BY 1 ORDER BY 2 DESC;

-- Heatmap: weekday by hour
SELECT day_name, hour_of_day, SUM(net_amount_inr) AS revenue_inr
FROM ecommerce.gold.fact_transactions_denorm
GROUP BY 1, 2;

-- Weekend vs weekday: average revenue per day
SELECT is_weekend, SUM(net_amount_inr) / COUNT(DISTINCT transaction_date) AS revenue_per_day
FROM ecommerce.gold.fact_transactions_denorm
GROUP BY 1;

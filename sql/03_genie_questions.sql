-- Questions to ask Genie, each with a hand-written query to check its answer against.

-- 1. How many transactions were made in USD?  (expected: 12,655)
SELECT COUNT(DISTINCT transaction_id) AS usd_transactions
FROM ecommerce.gold.gld_fact_order_items
WHERE unit_price_currency = 'USD';

-- 2. Revenue (INR) and number of order lines by month for 2025
SELECT DATE_TRUNC('MONTH', transaction_date) AS month,
       SUM(net_amount_inr) AS revenue_inr, COUNT(*) AS order_lines
FROM ecommerce.gold.gld_fact_order_items
WHERE YEAR(transaction_date) = 2025
GROUP BY 1 ORDER BY 1;

-- 3. Top 10 products by revenue in August, with category and brand
SELECT product_id, category_name, brand_name, SUM(net_amount_inr) AS revenue_inr
FROM ecommerce.gold.fact_transactions_denorm
WHERE year = 2025 AND month_name = 'August'
GROUP BY 1, 2, 3 ORDER BY 4 DESC LIMIT 10;

-- 4. Biggest revenue day, and the categories behind it  (expected: 2025-08-30)
WITH best_day AS (
  SELECT transaction_date
  FROM ecommerce.gold.fact_transactions_denorm
  GROUP BY 1 ORDER BY SUM(net_amount_inr) DESC LIMIT 1
)
SELECT transaction_date, category_name, SUM(net_amount_inr) AS revenue_inr
FROM ecommerce.gold.fact_transactions_denorm
WHERE transaction_date = (SELECT transaction_date FROM best_day)
GROUP BY 1, 2 ORDER BY 3 DESC;

-- 5. Average revenue per customer by channel and month
SELECT channel, DATE_TRUNC('MONTH', transaction_date) AS month,
       SUM(net_amount_inr) / COUNT(DISTINCT customer_id) AS revenue_per_customer
FROM ecommerce.gold.gld_fact_order_items
GROUP BY 1, 2 ORDER BY 1, 2;

-- 6. Customers by country
SELECT country, COUNT(*) AS customers
FROM ecommerce.gold.gld_dim_customers
GROUP BY 1 ORDER BY 2 DESC;

-- 7. Average revenue per order by region
SELECT c.country, c.region,
       SUM(f.net_amount_inr) / COUNT(DISTINCT f.transaction_id) AS revenue_per_order
FROM ecommerce.gold.gld_fact_order_items f
JOIN ecommerce.gold.gld_dim_customers c ON f.customer_id = c.customer_id
GROUP BY 1, 2 ORDER BY 3 DESC;

-- 8. Share of customers with more than one order, and their share of revenue
--    (expected: 16.34% of customers, 29.17% of revenue)
WITH per_customer AS (
  SELECT customer_id, COUNT(DISTINCT transaction_id) AS orders, SUM(net_amount_inr) AS revenue_inr
  FROM ecommerce.gold.gld_fact_order_items
  GROUP BY 1
)
SELECT ROUND(100 * COUNT_IF(orders > 1) / COUNT(*), 2) AS pct_customers,
       ROUND(100 * SUM(CASE WHEN orders > 1 THEN revenue_inr END) / SUM(revenue_inr), 2) AS pct_revenue
FROM per_customer;

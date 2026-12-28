-- Wide view behind the dashboard: order lines joined to date and product attributes.
CREATE OR REPLACE VIEW ecommerce.gold.fact_transactions_denorm AS
SELECT
  i.*,
  d.year, d.month_name, d.day_name, d.is_weekend, d.quarter, d.week,
  p.sku, p.category_code, p.category_name, p.brand_code, p.brand_name,
  p.color, p.size, p.rating_count,
  EXTRACT(HOUR FROM i.transaction_ts) AS hour_of_day
FROM ecommerce.gold.gld_fact_order_items i
JOIN ecommerce.gold.gld_dim_date d ON i.date_id = d.date_id
JOIN ecommerce.gold.gld_dim_products p ON i.product_id = p.product_id;

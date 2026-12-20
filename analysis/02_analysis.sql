-- SQLite queries. Each named SELECT is exported as a CSV by run.py.
-- Only the first two queries use every order status. One source row is an order line.
-- The weighted gross margin is 100 * SUM(profit) / SUM(sales).
-- Orders can span categories and discount levels. Never add those order counts.

-- export: 01_audit
SELECT COUNT(*) AS source_lines, COUNT(DISTINCT line_id) AS unique_line_ids,
       COUNT(DISTINCT order_id) AS source_orders, COUNT(DISTINCT sku) AS products,
       COUNT(DISTINCT order_date) AS calendar_dates, MIN(order_date) AS first_date, MAX(order_date) AS last_date,
       SUM(price*qty-discount <> sales) AS sales_errors,
       SUM(sales-cost <> profit) AS profit_errors,
       SUM(substr(order_date,1,7) <> order_month) AS month_errors,
       (SELECT count(*) FROM (SELECT order_id FROM sales GROUP BY order_id
         HAVING count(DISTINCT status)>1 OR count(DISTINCT market)>1 OR count(DISTINCT order_date)>1)) AS mixed_orders,
       (SELECT count(*) FROM (SELECT sku FROM sales GROUP BY sku
         HAVING count(DISTINCT category)>1 OR count(DISTINCT product)>1)) AS inconsistent_skus
FROM sales;

-- export: 02_order_status
SELECT status, count(*) AS order_lines, count(DISTINCT order_id) AS orders,
       sum(sales)/100.0 AS recorded_value, sum(profit)/100.0 AS recorded_gross_profit
FROM sales GROUP BY status ORDER BY orders DESC;

-- export: 03_completed_kpis
SELECT count(*) AS order_lines, count(DISTINCT order_id) AS orders, count(DISTINCT sku) AS products,
       count(DISTINCT customer_id) AS customers, sum(qty) AS units, sum(sales)/100.0 AS sales,
       sum(cost)/100.0 AS cost, sum(profit)/100.0 AS gross_profit, round(100.0*sum(profit)/sum(sales),4) AS margin_pct,
       round(sum(sales)/100.0/count(DISTINCT order_id),2) AS average_order_value,
       sum(profit<0) AS loss_lines
FROM completed;

-- export: 04_category
SELECT category, count(DISTINCT order_id) AS orders, sum(qty) AS units,
       sum(sales)/100.0 AS sales, sum(cost)/100.0 AS cost, sum(profit)/100.0 AS gross_profit,
       round(100.0*sum(profit)/sum(sales),4) AS margin_pct,
       round(100.0*sum(sales)/sum(sum(sales)) OVER (),4) AS sales_share_pct
FROM completed GROUP BY category ORDER BY margin_pct DESC;

-- export: 05_discount
SELECT band AS discount_pct, count(*) AS order_lines, sum(qty) AS units,
       sum(sales)/100.0 AS sales, sum(discount)/100.0 AS discount_value,
       sum(profit)/100.0 AS gross_profit, round(100.0*sum(profit)/sum(sales),4) AS margin_pct
FROM completed GROUP BY band ORDER BY band;

-- export: 06_market
SELECT market, count(DISTINCT order_id) AS orders, sum(qty) AS units,
       sum(sales)/100.0 AS sales, sum(profit)/100.0 AS gross_profit,
       round(100.0*sum(profit)/sum(sales),4) AS margin_pct
FROM completed GROUP BY market ORDER BY sales DESC;

-- export: 07_monthly
SELECT yr AS year, qtr AS quarter, mo AS month, count(DISTINCT order_id) AS orders, sum(qty) AS units,
       sum(sales)/100.0 AS sales, sum(profit)/100.0 AS gross_profit,
       round(100.0*sum(profit)/sum(sales),4) AS margin_pct,
       count(DISTINCT order_date) AS days, round(sum(qty)*1.0/count(DISTINCT order_date),3) AS units_per_day
FROM completed GROUP BY yr, mo, qtr ORDER BY yr, mo;

-- export: 08_calendar_month
-- All 1,096 calendar dates have completed sales. February covers 85 days including leap day.
SELECT mo AS month, count(DISTINCT order_date) AS days, sum(qty) AS units,
       round(sum(qty)*1.0/count(DISTINCT order_date),3) AS units_per_day, sum(sales)/100.0 AS sales,
       round(sum(sales)/100.0/count(DISTINCT order_date),2) AS sales_per_day,
       sum(profit)/100.0 AS gross_profit
FROM completed GROUP BY mo ORDER BY mo;

-- export: 09_category_quarter
WITH calendar AS (SELECT qtr, count(DISTINCT order_date) AS days FROM completed GROUP BY qtr)
SELECT c.category, c.qtr AS quarter, d.days, sum(c.qty) AS units,
       round(1.0*sum(c.qty)/d.days,3) AS units_per_day, sum(c.sales)/100.0 AS sales,
       sum(c.profit)/100.0 AS gross_profit, round(100.0*sum(c.profit)/sum(c.sales),4) AS margin_pct
FROM completed c JOIN calendar d USING(qtr)
GROUP BY c.category,c.qtr,d.days ORDER BY c.category,c.qtr;

-- export: 10_product
-- There is no subcategory or inventory field. Analyze individual products within categories.
-- Days per unit describes observed selling pace, independent of on-hand inventory.
WITH p AS (
 SELECT sku, product, category, sum(CASE WHEN yr=2023 THEN qty ELSE 0 END) AS units_2023,
        sum(CASE WHEN yr=2024 THEN qty ELSE 0 END) AS units_2024,
        sum(CASE WHEN yr=2025 THEN qty ELSE 0 END) AS units_2025,
        sum(qty) AS units, sum(sales) AS s, sum(profit) AS g
 FROM completed GROUP BY sku, product, category
)
SELECT sku, product, category, units_2023, units_2024, units_2025, units,
       s/100.0 AS sales, g/100.0 AS gross_profit, round(100.0*g/s,6) AS margin_pct,
       round(1096.0/units,6) AS days_per_unit FROM p ORDER BY sku;

-- export: 11_category_discount
SELECT category, band AS discount_pct, count(*) AS order_lines, sum(qty) AS units,
       sum(sales)/100.0 AS sales, sum(profit)/100.0 AS gross_profit,
       round(100.0*sum(profit)/sum(sales),4) AS margin_pct
FROM completed GROUP BY category, band ORDER BY category, band;

-- export: 12_product_quarter
SELECT sku, category, qtr AS quarter, sum(qty) AS units, sum(sales)/100.0 AS sales,
       sum(profit)/100.0 AS gross_profit, round(100.0*sum(profit)/sum(sales),4) AS margin_pct
FROM completed GROUP BY sku, category, qtr ORDER BY sku, qtr;

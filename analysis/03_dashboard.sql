-- Integer hundredths feed the browser. Compute distinct orders for each category and
-- for the whole basket separately. Market and month are constant within each order.
WITH cells AS (
 SELECT yr,mo,market,category,order_id,qty,sales,profit,band,discount FROM completed
 UNION ALL
 SELECT yr,mo,market,'All',order_id,qty,sales,profit,band,discount FROM completed
)
SELECT yr, mo, market, category, count(DISTINCT order_id), sum(qty), sum(sales), sum(profit),
       sum(CASE WHEN band=0 THEN sales ELSE 0 END), sum(CASE WHEN band=0 THEN profit ELSE 0 END),
       sum(CASE WHEN band=5 THEN sales ELSE 0 END), sum(CASE WHEN band=5 THEN profit ELSE 0 END),
       sum(CASE WHEN band=10 THEN sales ELSE 0 END), sum(CASE WHEN band=10 THEN profit ELSE 0 END),
       sum(CASE WHEN band=15 THEN sales ELSE 0 END), sum(CASE WHEN band=15 THEN profit ELSE 0 END),
       sum(CASE WHEN band=15 THEN sales+discount ELSE 0 END)
FROM cells GROUP BY yr, mo, market, category ORDER BY yr, mo, market, category;

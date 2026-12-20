-- SQLite. Run by analysis/run.py, which loads sales_lines.csv after creating the table.
-- Monetary data are parsed as integer hundredths. Source currency is unspecified.
CREATE TABLE sales (
    line_id TEXT PRIMARY KEY, order_id TEXT NOT NULL, order_date TEXT NOT NULL,
    order_month TEXT NOT NULL, status TEXT NOT NULL, customer_id TEXT NOT NULL,
    market TEXT NOT NULL, channel TEXT NOT NULL, segment TEXT NOT NULL,
    sku TEXT NOT NULL, product TEXT NOT NULL, category TEXT NOT NULL,
    qty INTEGER NOT NULL CHECK(qty > 0), price INTEGER NOT NULL CHECK(price > 0),
    discount INTEGER NOT NULL CHECK(discount >= 0), sales INTEGER NOT NULL CHECK(sales > 0),
    cost INTEGER NOT NULL CHECK(cost >= 0), profit INTEGER NOT NULL
);
CREATE VIEW completed AS
SELECT *, CAST(substr(order_date,1,4) AS INTEGER) AS yr,
       CAST(substr(order_date,6,2) AS INTEGER) AS mo,
       (CAST(substr(order_date,6,2) AS INTEGER)-1)/3+1 AS qtr,
       CAST(round(discount * 100.0 / (price * qty)) AS INTEGER) AS band
FROM sales WHERE status = 'completed';

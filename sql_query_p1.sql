/*
Retail Sales Analysis | PostgreSQL
Create a database first (for example: retail_sales_db), then run this script in it.

Workflow:
1. Run the staging-table section.
2. Import the CSV into retail_sales_staging (see README for the exact psql \copy command).
3. Run the remaining sections. The raw staging table is retained for auditability.
*/

-- 1. RAW STAGING TABLE
-- Source CSV headers include transactions_id and the source typo quantiy.
-- TEXT staging columns safely preserve blank fields during import.
DROP TABLE IF EXISTS retail_sales_staging;
CREATE TABLE retail_sales_staging (
    transactions_id TEXT,
    sale_date TEXT,
    sale_time TEXT,
    customer_id TEXT,
    gender TEXT,
    age TEXT,
    category TEXT,
    quantiy TEXT,
    price_per_unit TEXT,
    cogs TEXT,
    total_sale TEXT
);

-- Import after creating the staging table.
-- Run in psql from the directory containing the CSV:
-- \copy retail_sales_staging FROM 'SQL - Retail Sales Analysis_utf .csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 2. DATA QUALITY REVIEW
SELECT COUNT(*) AS raw_row_count FROM retail_sales_staging;

SELECT
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(transactions_id), '') IS NULL) AS missing_transaction_id,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(sale_date), '') IS NULL) AS missing_sale_date,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(sale_time), '') IS NULL) AS missing_sale_time,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(customer_id), '') IS NULL) AS missing_customer_id,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(age), '') IS NULL) AS missing_age,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(quantiy), '') IS NULL) AS missing_quantity,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(price_per_unit), '') IS NULL) AS missing_price,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(cogs), '') IS NULL) AS missing_cogs,
    COUNT(*) FILTER (WHERE NULLIF(BTRIM(total_sale), '') IS NULL) AS missing_total_sale
FROM retail_sales_staging;

-- Inspect rows missing fields needed for sales analysis.
-- Age is nullable: a missing age should not discard an otherwise valid sale.
SELECT *
FROM retail_sales_staging
WHERE NULLIF(BTRIM(transactions_id), '') IS NULL
   OR NULLIF(BTRIM(sale_date), '') IS NULL
   OR NULLIF(BTRIM(sale_time), '') IS NULL
   OR NULLIF(BTRIM(customer_id), '') IS NULL
   OR NULLIF(BTRIM(gender), '') IS NULL
   OR NULLIF(BTRIM(category), '') IS NULL
   OR NULLIF(BTRIM(quantiy), '') IS NULL
   OR NULLIF(BTRIM(price_per_unit), '') IS NULL
   OR NULLIF(BTRIM(cogs), '') IS NULL
   OR NULLIF(BTRIM(total_sale), '') IS NULL;

-- 3. CLEAN ANALYTICS TABLE
-- Rebuild this table after each fresh staging import.
-- Incomplete core sales records are excluded; missing age is retained as NULL.
DROP TABLE IF EXISTS retail_sales;
CREATE TABLE retail_sales (
    transaction_id BIGINT PRIMARY KEY,
    sale_date DATE NOT NULL,
    sale_time TIME NOT NULL,
    customer_id BIGINT NOT NULL,
    gender VARCHAR(15) NOT NULL,
    age INTEGER,
    category VARCHAR(35) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    price_per_unit NUMERIC(12,2) NOT NULL,
    cogs NUMERIC(12,2) NOT NULL,
    total_sale NUMERIC(12,2) NOT NULL
);

INSERT INTO retail_sales (
    transaction_id, sale_date, sale_time, customer_id, gender,
    age, category, quantity, price_per_unit, cogs, total_sale
)
SELECT
    BTRIM(transactions_id)::BIGINT,
    BTRIM(sale_date)::DATE,
    BTRIM(sale_time)::TIME,
    BTRIM(customer_id)::BIGINT,
    BTRIM(gender),
    NULLIF(BTRIM(age), '')::INTEGER,
    BTRIM(category),
    BTRIM(quantiy)::INTEGER,
    BTRIM(price_per_unit)::NUMERIC(12,2),
    BTRIM(cogs)::NUMERIC(12,2),
    BTRIM(total_sale)::NUMERIC(12,2)
FROM retail_sales_staging
WHERE NULLIF(BTRIM(transactions_id), '') IS NOT NULL
  AND NULLIF(BTRIM(sale_date), '') IS NOT NULL
  AND NULLIF(BTRIM(sale_time), '') IS NOT NULL
  AND NULLIF(BTRIM(customer_id), '') IS NOT NULL
  AND NULLIF(BTRIM(gender), '') IS NOT NULL
  AND NULLIF(BTRIM(category), '') IS NOT NULL
  AND NULLIF(BTRIM(quantiy), '') IS NOT NULL
  AND NULLIF(BTRIM(price_per_unit), '') IS NOT NULL
  AND NULLIF(BTRIM(cogs), '') IS NOT NULL
  AND NULLIF(BTRIM(total_sale), '') IS NOT NULL;

CREATE INDEX idx_retail_sales_date ON retail_sales(sale_date);
CREATE INDEX idx_retail_sales_customer ON retail_sales(customer_id);
CREATE INDEX idx_retail_sales_category ON retail_sales(category);

-- Confirm the cleaned dataset.
SELECT COUNT(*) AS clean_transaction_count FROM retail_sales;
SELECT COUNT(DISTINCT customer_id) AS unique_customers FROM retail_sales;
SELECT DISTINCT category FROM retail_sales ORDER BY category;

-- 4. BUSINESS ANALYSIS

-- Q1. Transactions recorded on November 5, 2022.
SELECT *
FROM retail_sales
WHERE sale_date = DATE '2022-11-05'
ORDER BY sale_time;

-- Q2. Clothing transactions with more than four units in November 2022.
SELECT *
FROM retail_sales
WHERE category = 'Clothing'
  AND sale_date >= DATE '2022-11-01'
  AND sale_date < DATE '2022-12-01'
  AND quantity > 4
ORDER BY sale_date, sale_time;

-- Q3. Revenue and transaction count by category.
SELECT
    category,
    SUM(total_sale) AS total_revenue,
    COUNT(*) AS transaction_count,
    ROUND(AVG(total_sale), 2) AS average_transaction_value
FROM retail_sales
GROUP BY category
ORDER BY total_revenue DESC;

-- Q4. Average known customer age for Beauty transactions.
SELECT ROUND(AVG(age), 1) AS average_customer_age
FROM retail_sales
WHERE category = 'Beauty' AND age IS NOT NULL;

-- Q5. High-value transactions above $1,000.
SELECT *
FROM retail_sales
WHERE total_sale > 1000
ORDER BY total_sale DESC;

-- Q6. Transaction count and revenue by category and gender.
SELECT
    category,
    gender,
    COUNT(*) AS transaction_count,
    SUM(total_sale) AS total_revenue
FROM retail_sales
GROUP BY category, gender
ORDER BY category, gender;

-- Q7. Highest-revenue month in each year.
WITH monthly_sales AS (
    SELECT DATE_TRUNC('month', sale_date)::DATE AS sales_month,
           SUM(total_sale) AS monthly_revenue
    FROM retail_sales
    GROUP BY DATE_TRUNC('month', sale_date)
),
ranked_months AS (
    SELECT sales_month, monthly_revenue,
           RANK() OVER (
               PARTITION BY EXTRACT(YEAR FROM sales_month)
               ORDER BY monthly_revenue DESC
           ) AS revenue_rank
    FROM monthly_sales
)
SELECT sales_month, monthly_revenue
FROM ranked_months
WHERE revenue_rank = 1
ORDER BY sales_month;

-- Q8. Top five customers by total revenue.
SELECT customer_id,
       SUM(total_sale) AS customer_revenue,
       COUNT(*) AS transaction_count
FROM retail_sales
GROUP BY customer_id
ORDER BY customer_revenue DESC
LIMIT 5;

-- Q9. Unique customers by category.
SELECT category, COUNT(DISTINCT customer_id) AS unique_customers
FROM retail_sales
GROUP BY category
ORDER BY unique_customers DESC;

-- Q10. Transactions by time-of-day shift.
WITH transactions_by_shift AS (
    SELECT CASE
        WHEN sale_time < TIME '12:00' THEN 'Morning'
        WHEN sale_time < TIME '17:00' THEN 'Afternoon'
        ELSE 'Evening'
    END AS sales_shift
    FROM retail_sales
)
SELECT sales_shift, COUNT(*) AS transaction_count
FROM transactions_by_shift
GROUP BY sales_shift
ORDER BY CASE sales_shift
    WHEN 'Morning' THEN 1
    WHEN 'Afternoon' THEN 2
    ELSE 3
END;

-- 5. RECONCILIATION CHECK
SELECT COUNT(*) AS transaction_count,
       SUM(total_sale) AS total_revenue,
       ROUND(AVG(total_sale), 2) AS average_transaction_value,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM retail_sales;

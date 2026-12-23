# Retail Sales Analysis | SQL

A PostgreSQL portfolio project exploring retail transactions and answering business questions about revenue, customers, product categories, monthly performance and sales timing.

## Business objective

A retail manager wants to understand which product categories generate revenue, when sales are strongest, how customers contribute to sales, and how transactions vary by time of day. This project uses SQL to turn transaction-level data into information that can support those decisions.

## Dataset

- **File:** `SQL - Retail Sales Analysis_utf .csv`
- **Raw records:** 2,000
- **Fields:** transaction ID, sale date/time, customer ID, gender, age, category, quantity, price, cost of goods sold and total sale.
- **Period represented:** 2022–2023.
- **Data-quality observations:** 10 records have a missing age; 3 records have missing quantity, price, cost and total-sale values.

The cleaning approach retains transactions with complete sales fields and keeps missing age as NULL. This avoids discarding valid sales simply because demographic information is unavailable. The original CSV is preserved.

## Tools

- PostgreSQL
- SQL: CTEs, aggregate functions, CASE expressions, date/time functions, window functions and indexes

## Analysis workflow

1. Load the CSV into a raw staging table.
2. Review missing values and incomplete transactions.
3. Create a typed analytics table.
4. Exclude only records missing fields required for sales analysis.
5. Answer ten business questions.
6. Reconcile transaction count, revenue and unique-customer totals.

## Verified dataset observations

These figures were calculated from the committed CSV. Revenue totals include rows with a populated `total_sale`; the clean analysis table excludes the three records missing core sales fields.

| Measure | Result |
|---|---:|
| Raw records | 2,000 |
| Records with complete core sales fields | 1,997 |
| Unique customers in raw data | 155 |
| Revenue represented by populated total-sale values | $911,720 |
| Clothing revenue | $311,070 |
| Electronics revenue | $313,810 |
| Beauty revenue | $286,840 |
| Transactions above $1,000 | 306 |
| Highest-revenue month in raw data | December 2022 — $72,880 |

These are descriptive results from this dataset, not forecasts or causal conclusions.

## Business questions answered

- What transactions occurred on a selected date?
- Which Clothing transactions exceeded four units in November 2022?
- How do revenue and transaction counts compare by category?
- What is the average known age of Beauty customers?
- Which transactions exceeded $1,000?
- How do transaction counts and revenue vary by gender and category?
- Which month generated the most revenue in each year?
- Who are the five highest-revenue customers?
- How many unique customers purchased in each category?
- How are transactions distributed across morning, afternoon and evening?

## Repository contents

- `sql_query_p1.sql` — staging setup, data-quality review, cleaning, analysis and reconciliation.
- `SQL - Retail Sales Analysis_utf .csv` — source dataset.

## How to run

1. Install PostgreSQL and create a database, for example `retail_sales_db`.
2. Open `sql_query_p1.sql` and run the staging-table section first.
3. Import the CSV into `retail_sales_staging`.

   With the PostgreSQL command-line client (`psql`), run this from the directory containing the CSV:

   ```sql
   \copy retail_sales_staging FROM 'SQL - Retail Sales Analysis_utf .csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
   ```

4. Run the remaining sections of the script, starting with the data-quality review.
5. Review the final reconciliation query.

**Note:** `\copy` is a psql client command, not standard SQL. In pgAdmin, use Import/Export to load the CSV into the staging table instead.

## Limitations and next steps

- The dataset does not include inventory, promotions, store locations or customer acquisition costs.
- Missing age values are not imputed.
- The analysis is descriptive and does not establish why sales changed.
- A useful next step would be to build a Power BI dashboard from the cleaned results and add inventory or promotion data for deeper analysis.

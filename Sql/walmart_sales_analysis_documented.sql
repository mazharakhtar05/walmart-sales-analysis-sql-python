/*
===============================================================================
PROJECT: Walmart Sales Analysis
DATABASE: PostgreSQL
TABLE: walmart
SOURCE DATASET: walmart_data_analysis.csv

PROJECT OBJECTIVE
Explore Walmart transaction data and answer business questions related to:
- Dataset structure and basic data quality
- Payment-method usage and sales volume
- Customer ratings by branch, city, and product category
- Busiest weekdays and sales shifts
- Revenue and estimated profit by product category
- Branch-level payment preferences
- Year-over-year revenue decline by branch

DATASET PROFILE (based on the supplied CSV)
- Records / transactions: 9,969
- Branches: 100
- Cities: 98
- Product categories: 6
- Date coverage: 2019-01-01 to 2023-12-31
- Maximum quantity in a single transaction: 10

IMPORTANT DEFINITIONS
- Transaction count: COUNT(*) (one row is treated as one transaction).
- Quantity sold: SUM(quantity).
- Revenue: SUM(total_amount).
- Estimated profit: SUM(total_amount * profit_margin).
  This assumes profit_margin is stored as a decimal ratio (for example, 0.20
  means 20%). The supplied CSV's calculated value matches total_profit ($)
  up to floating-point precision.
- Revenue decline (%):
  ((previous_year_revenue - current_year_revenue)
   / previous_year_revenue) * 100

NOTES
- The SQL below uses PostgreSQL syntax.
- The table is assumed to be named walmart.
- PostgreSQL folds unquoted identifiers to lowercase. Therefore, references
  such as Branch and branch resolve to the same unquoted identifier.
- Ranking queries use RANK(), so ties are intentionally retained.

*/

/*=============================================================================
  
  DATA TYPE CORRECTION – TIME COLUMN

  Problem:
  While inserting the Pandas DataFrame into PostgreSQL using df.to_sql(),
  an InvalidDatetimeFormat error occurred.

  Root Cause:
  The 'time' column in the existing PostgreSQL table was defined as
  TIMESTAMP WITHOUT TIME ZONE, whereas the Pandas DataFrame contained
  only time values (e.g., 13:08:00).

  Solution:
  Changed the PostgreSQL column data type from TIMESTAMP to TIME using
  ALTER TABLE.

  SQL COMMAND:
=============================================================================*/

ALTER TABLE walmart
ALTER COLUMN time TYPE TIME
USING time::TIME;

/*
  Explanation:
  - ALTER TABLE: Modifies the existing table structure.
  - ALTER COLUMN: Specifies the column whose data type needs modification.
  - TYPE TIME: Changes the column data type to TIME WITHOUT TIME ZONE.
  - USING time::TIME: Explicitly converts existing column values into TIME.

  Result:
  The data type mismatch was resolved, and the Pandas DataFrame could
  subsequently be inserted into PostgreSQL without the previous error.

  Learning:
  Always ensure that Pandas DataFrame column types are compatible with
  the corresponding PostgreSQL table column types before using to_sql().
=============================================================================*/

/*=============================================================================
  1. DATASET EXPLORATION
  Purpose: Inspect the table, understand its size, identify payment methods,
           count branches, and check the maximum transaction quantity.
=============================================================================*/

-- 1.1 Preview all columns and records.
SELECT *
FROM walmart;

-- 1.2 Count the total number of transaction records.
SELECT COUNT(*) AS total_transactions
FROM walmart;

-- 1.3 List the distinct payment methods available in the dataset.
SELECT DISTINCT payment_method
FROM walmart
ORDER BY payment_method;

-- 1.4 Count the number of unique branches.
SELECT COUNT(DISTINCT branch) AS total_branches
FROM walmart;

-- 1.5 Find the maximum quantity purchased in a single transaction.
SELECT MAX(quantity) AS maximum_quantity_per_transaction
FROM walmart;

-- 1.6 Check which calendar years are represented in the dataset.
-- This is useful before performing year-over-year comparisons.
SELECT DISTINCT EXTRACT(YEAR FROM date) AS sales_year
FROM walmart
ORDER BY sales_year;


/*=============================================================================
  2. PAYMENT METHOD ANALYSIS
  Business question:
  How do payment methods differ in terms of transaction count and quantity
  of items sold?

  Interpretation:
  COUNT(*) measures the number of transaction rows for each payment method.
  SUM(quantity) measures the total units sold through that method.
=============================================================================*/

SELECT
    payment_method,
    COUNT(*) AS no_of_transactions,
    SUM(quantity) AS total_quantity_sold
FROM walmart
GROUP BY payment_method
ORDER BY no_of_transactions DESC;


/*=============================================================================
  3. HIGHEST-RATED CATEGORY IN EACH BRANCH
  Business question:
  Which product category receives the highest average customer rating
  within each branch?

  Method:
  1. Calculate the average rating for every branch-category combination.
  2. Rank categories within each branch by average rating, highest first.
  3. Keep rank 1. RANK() preserves ties if multiple categories share the
     highest average rating.
=============================================================================*/

SELECT
    branch,
    category,
    avg_rating
FROM (
    SELECT
        branch,
        category,
        AVG(rating) AS avg_rating,
        RANK() OVER (
            PARTITION BY branch
            ORDER BY AVG(rating) DESC
        ) AS rank_position
    FROM walmart
    GROUP BY branch, category
) AS ranked_categories
WHERE rank_position = 1
ORDER BY branch;


/*=============================================================================
  4. BUSIEST WEEKDAY FOR EACH BRANCH
  Business question:
  Which weekday has the highest number of transactions in each branch?

  Method:
  - Convert the date into a weekday name.
  - Count transactions for each branch and weekday across the full dataset.
  - Rank weekdays within each branch by transaction count.
  - Return the busiest weekday(s) for each branch.

  Note: This measures weekday transaction volume across all years combined;
        it does not identify a separate busiest weekday for each year.
=============================================================================*/

SELECT
    branch,
    day_name,
    no_of_transactions
FROM (
    SELECT
        branch,
        TRIM(TO_CHAR(date, 'Day')) AS day_name,
        COUNT(*) AS no_of_transactions,
        RANK() OVER (
            PARTITION BY branch
            ORDER BY COUNT(*) DESC
        ) AS rank_position
    FROM walmart
    GROUP BY branch, TRIM(TO_CHAR(date, 'Day'))
) AS ranked_days
WHERE rank_position = 1
ORDER BY branch;


/*=============================================================================
  5. TOTAL QUANTITY SOLD BY PAYMENT METHOD
  Business question:
  How many total units were sold through each payment method?

  Note: This is a focused version of Section 2. Section 2 also reports the
        number of transactions, while this query reports quantity only.
=============================================================================*/

SELECT
    payment_method,
    SUM(quantity) AS total_quantity_sold
FROM walmart
GROUP BY payment_method
ORDER BY total_quantity_sold DESC;


/*=============================================================================
  6. CUSTOMER RATINGS BY CITY AND CATEGORY
  Business question:
  What are the minimum, maximum, and average customer ratings for each
  product category in every city?

  Method:
  Group records by city and category, then calculate the three rating metrics.
=============================================================================*/

SELECT
    city,
    category,
    MIN(rating) AS min_rating,
    MAX(rating) AS max_rating,
    ROUND(AVG(rating)::numeric, 2) AS avg_rating
FROM walmart
GROUP BY city, category
ORDER BY city, category;


/*=============================================================================
  7. REVENUE AND ESTIMATED PROFIT BY CATEGORY
  Business question:
  Which product categories generate the highest revenue and estimated profit?

  Definitions:
  - Revenue = total_amount
  - Estimated profit = total_amount * profit_margin

  Important:
  unit_price * quantity represents sales value/revenue, not profit by itself.
  The profit calculation below applies the profit margin to revenue.
=============================================================================*/

SELECT
    category,
    SUM(total_amount) AS total_revenue,
    ROUND(SUM(total_amount * profit_margin)::numeric, 2) AS estimated_profit
FROM walmart
GROUP BY category
ORDER BY estimated_profit DESC;


/*=============================================================================
  8. MOST COMMON PAYMENT METHOD IN EACH BRANCH
  Business question:
  What is the preferred (most frequently used) payment method in each branch?

  Method:
  - Count transactions for each branch-payment-method combination.
  - Rank payment methods within each branch.
  - Return rank 1. Ties are retained.
=============================================================================*/

WITH payment_method_counts AS (
    SELECT
        branch,
        payment_method,
        COUNT(*) AS total_transactions,
        RANK() OVER (
            PARTITION BY branch
            ORDER BY COUNT(*) DESC
        ) AS rank_position
    FROM walmart
    GROUP BY branch, payment_method
)
SELECT
    branch,
    payment_method,
    total_transactions
FROM payment_method_counts
WHERE rank_position = 1
ORDER BY branch;


/*=============================================================================
  9. TRANSACTION DISTRIBUTION BY SALES SHIFT
  Business question:
  How are transactions distributed across morning, afternoon, and evening
  for each branch?

  Shift definitions used in this analysis:
  - Morning:   before 12:00 (00:00-11:59)
  - Afternoon: 12:00-17:59
  - Evening:   18:00-23:59

  Method:
  EXTRACT(HOUR FROM time::time) obtains the hour from the time value.
  CASE assigns each transaction to a shift, and COUNT(*) counts transactions.
=============================================================================*/

SELECT
    branch,
    CASE
        WHEN EXTRACT(HOUR FROM time::time) < 12 THEN 'MORNING'
        WHEN EXTRACT(HOUR FROM time::time) BETWEEN 12 AND 17 THEN 'AFTERNOON'
        ELSE 'EVENING'
    END AS sales_shift,
    COUNT(*) AS no_of_transactions
FROM walmart
GROUP BY
    branch,
    CASE
        WHEN EXTRACT(HOUR FROM time::time) < 12 THEN 'MORNING'
        WHEN EXTRACT(HOUR FROM time::time) BETWEEN 12 AND 17 THEN 'AFTERNOON'
        ELSE 'EVENING'
    END
ORDER BY branch, no_of_transactions DESC;


/*=============================================================================
  10. TOP 5 BRANCHES WITH THE HIGHEST REVENUE DECLINE (2022 vs 2023)
  Business question:
  Which five branches experienced the largest percentage decrease in revenue
  from 2022 to 2023?

  Method:
  1. Aggregate revenue by branch for 2022.
  2. Aggregate revenue by branch for 2023.
  3. Join the two yearly summaries by branch.
  4. Calculate the percentage decline relative to 2022 revenue.
  5. Keep branches where 2023 revenue is lower, sort by decline, and return 5.

  Formula:
  Revenue decline (%) =
      ((2022 revenue - 2023 revenue) / 2022 revenue) * 100

  Note: The denominator is prior-year (2022) revenue. The query only includes
        branches present in both yearly summaries because it uses an INNER JOIN.
=============================================================================*/

WITH revenue_2022 AS (
    SELECT
        branch,
        SUM(total_amount) AS revenue
    FROM walmart
    WHERE EXTRACT(YEAR FROM date) = 2022
    GROUP BY branch
),
revenue_2023 AS (
    SELECT
        branch,
        SUM(total_amount) AS revenue
    FROM walmart
    WHERE EXTRACT(YEAR FROM date) = 2023
    GROUP BY branch
)
SELECT
    previous_year.branch,
    previous_year.revenue AS revenue_2022,
    current_year.revenue AS revenue_2023,
    ROUND(
        (
            (previous_year.revenue - current_year.revenue)
            / NULLIF(previous_year.revenue, 0)
        )::numeric * 100,
        2
    ) AS revenue_decline_percentage
FROM revenue_2022 AS previous_year
INNER JOIN revenue_2023 AS current_year
    ON previous_year.branch = current_year.branch
WHERE previous_year.revenue > current_year.revenue
ORDER BY revenue_decline_percentage DESC
LIMIT 5;


/*=============================================================================
  11. KEY OBSERVATIONS FROM THE SUPPLIED CSV
  These are dataset-level observations calculated from the supplied CSV file.
  They are included as documentation, not as hard-coded SQL query results.

  - The dataset contains 9,969 transaction rows across 100 branches and
    98 cities, covering 2019 through 2023.
  - Credit card is the most frequently used payment method in the supplied
    data (4,256 transactions), followed by Ewallet (3,881) and Cash (1,832).
  - Fashion accessories has the highest category revenue in the supplied
    data (approximately 489,480.90), narrowly followed by Home and lifestyle
    (approximately 489,250.06).
  - Tuesday has the highest overall transaction count by weekday in the
    supplied data (1,479 transactions). This is across all branches and years.
  - Afternoon has the highest overall transaction count by shift
    (4,636 transactions), followed by Evening (3,246) and Morning (2,087).
  - WALM045 has the largest percentage revenue decline among branches
    comparing 2022 with 2023 in the supplied data (approximately 62.62%).

  Validate these observations by running the relevant queries against the
  same loaded dataset. Results can differ if the database table is updated
  or the import process changes.
=============================================================================*/

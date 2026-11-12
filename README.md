# Walmart Sales Analysis

A hands-on data analytics project using **Python, Pandas, PostgreSQL and SQL**. This README documents the actual workflow, selected code, and result previews from the supplied dataset. It is designed to let a reviewer see not only what was analysed, but also **how it was done and what the output looked like**.

> **Analysis scope:** This project contains data cleaning, feature engineering, Pandas-based tabular analysis and PostgreSQL business queries. It does not currently include charts, dashboards, Matplotlib or Seaborn visualisations.

## Project at a glance

| Item | Details |
|---|---|
| Dataset | [Walmart 10K Sales Dataset – Kaggle](https://www.kaggle.com/datasets/najir0123/walmart-10k-sales-datasets) |
| Raw file | `Walmart.csv` |
| Database | PostgreSQL – `walmart_db` |
| Table | `walmart` |
| Python environment | Jupyter Notebook |
| Main libraries | Pandas, NumPy, SQLAlchemy, psycopg2 |
| SQL dialect | PostgreSQL |

## Dataset profile and cleaning results

| Metric | Result |
|---|---:|
| Raw records | 10,051 |
| Duplicate rows removed | 51 |
| Rows with missing values removed | 31 |
| Final cleaned records | 9,969 |
| Branches | 100 |
| Cities | 98 |
| Product categories | 6 |
| Date coverage | 2019–2023 |

### Workflow

1. Load the CSV with Pandas and inspect the structure.
2. Identify and remove duplicate records and rows with missing values.
3. Clean `unit_price` and convert it to a numeric data type.
4. Create revenue and estimated-profit columns.
5. Perform grouped analysis in Pandas.
6. Convert dates, standardise column names and connect to PostgreSQL.
7. Load the processed data into the `walmart` table.
8. Use PostgreSQL queries to answer 10 business questions.

---

# Part 1 – Python: cleaning, feature engineering and analysis

The code below is taken from the project notebook (with local machine paths and database credentials intentionally excluded). The result previews are from the supplied dataset after the same cleaning steps.

## 1. Load and inspect the dataset

```python
import pandas as pd
import numpy as np

# Load the Walmart dataset
df = pd.read_csv("Walmart.csv")

# Preview records and inspect schema
df.head()
df.info()
```

**Output – first five records (selected columns):**

| invoice_id | Branch | City | category | unit_price | quantity | date |
|---:|---|---|---|---:|---:|---|
| 1 | WALM003 | San Antonio | Health and beauty | $74.69 | 7 | 05/01/19 |
| 2 | WALM048 | Harlingen | Electronic accessories | $15.28 | 5 | 08/03/19 |
| 3 | WALM067 | Haltom City | Home and lifestyle | $46.33 | 7 | 03/03/19 |
| 4 | WALM064 | Bedford | Health and beauty | $58.22 | 8 | 27/01/19 |
| 5 | WALM013 | Irving | Sports and travel | $86.31 | 7 | 08/02/19 |

`df.info()` initially showed **10,051 rows and 11 columns**. `unit_price` was stored as an object/string column, and `unit_price` and `quantity` each had 31 missing values.

## 2. Remove duplicates and missing values

```python
# Count duplicate rows
df.duplicated().sum()

# Remove duplicate rows
df.drop_duplicates(inplace=True)

# Check missing values
df.isnull().sum()

# Remove rows containing missing values
df.dropna(inplace=True)

# Check final dimensions
df.shape
```

**Output:**

```text
Duplicate rows found: 51
Duplicate rows after cleaning: 0
Missing values: 31 in unit_price and 31 in quantity
Final shape: (9969, 11)
```

## 3. Clean unit price and create calculated columns

```python
# Remove the dollar sign and convert unit_price to float
df['unit_price'] = df['unit_price'].str.replace('$', '', regex=False)
df['unit_price'] = df['unit_price'].astype(float)

# Calculate transaction revenue and estimated profit
df['total_amount'] = df['unit_price'] * df['quantity']
df['profit_per_quantity ($)'] = (
    df['total_amount'] * df['profit_margin'] / df['quantity']
)
df['total_profit ($)'] = (
    df['profit_per_quantity ($)'] * df['quantity']
)
```

**Output – calculated values for the first five transactions:**

| invoice_id | total_amount | profit_per_quantity ($) | total_profit ($) |
|---:|---:|---:|---:|
| 1 | 522.83 | 35.8512 | 250.9584 |
| 2 | 76.40 | 7.3344 | 36.6720 |
| 3 | 324.31 | 15.2889 | 107.0223 |
| 4 | 465.76 | 19.2126 | 153.7008 |
| 5 | 604.17 | 41.4288 | 290.0016 |

*Profit calculations assume `profit_margin` is stored as a decimal fraction (for example, `0.20` means 20%).*

## 4. City-wise sales and profit analysis

```python
city_analysis = df.groupby('City').agg(
    total_sales_amount=('total_amount', 'sum'),
    total_profit=('total_profit ($)', 'sum')
).reset_index()

city_analysis = city_analysis.sort_values(
    by='total_sales_amount', ascending=False
)

city_analysis.head(10)
```

**Output – top 10 cities by sales amount:**

| City        |   total_sales_amount |   total_profit |
|:------------|---------------------:|---------------:|
| Weslaco     |              46351.8 |       15296.1  |
| Waxahachie  |              40703.3 |       13432.1  |
| Plano       |              25688.3 |       12330.4  |
| San Antonio |              24950.6 |       11456.7  |
| Port Arthur |              24524.4 |        8093.04 |
| Richardson  |              24460.6 |       11741.1  |
| Rockwall    |              24077.7 |        7945.64 |
| Round Rock  |              23327.3 |       11197.1  |
| Schertz     |              23095.4 |        7621.49 |
| San Marcos  |              22124.5 |        7301.09 |

## 5. Category-wise sales, profit and quantity

```python
category_wise_analysis = df.groupby('category').agg(
    total_sales_amount=('total_amount', 'sum'),
    total_profit=('total_profit ($)', 'sum'),
    total_quantity=('quantity', 'sum')
).reset_index()

category_wise_analysis = category_wise_analysis.sort_values(
    by='total_quantity', ascending=False
)
category_wise_analysis.head(6)
```

**Output:**

| category               |   total_sales_amount |   total_profit |   total_quantity |
|:-----------------------|---------------------:|---------------:|-----------------:|
| Fashion accessories    |             489481   |       192315   |             9653 |
| Home and lifestyle     |             489250   |       192214   |             9610 |
| Electronic accessories |              78175   |        30772.5 |             1494 |
| Food and beverages     |              53471.3 |        21552.9 |              952 |
| Sports and travel      |              52497.9 |        20613.8 |              920 |
| Health and beauty      |              46851.2 |        18671.7 |              854 |

## 6. Payment-method revenue analysis

```python
payment_analysis = df.groupby('payment_method')['total_amount'].sum().reset_index()
payment_analysis = payment_analysis.sort_values(
    by='total_amount', ascending=False
)
payment_analysis
```

**Output – total revenue by payment method:**

| payment_method   |   total_revenue |
|:-----------------|----------------:|
| Credit card      |          488821 |
| Ewallet          |          457316 |
| Cash             |          263589 |

## 7. Average customer rating by category

```python
high_rating_items = df.groupby('category')['rating'].mean().reset_index()
high_rating_items = high_rating_items.sort_values(
    by='rating', ascending=False
)
high_rating_items
```

**Output:**

| category               |   average_rating |
|:-----------------------|-----------------:|
| Food and beverages     |            7.113 |
| Health and beauty      |            7.003 |
| Sports and travel      |            6.916 |
| Electronic accessories |            5.912 |
| Fashion accessories    |            5.782 |
| Home and lifestyle     |            5.739 |

---

# Part 2 – PostgreSQL: business questions, SQL code and result previews

The following queries are from the documented SQL script. Result previews are calculated from the same cleaned source data using the equivalent grouping and formulas. Run the SQL in PostgreSQL to reproduce the database output. For large result sets, only a useful preview is shown here; the SQL returns the full result set.

## 2. Payment method analysis

```sql
SELECT
    payment_method,
    COUNT(*) AS no_of_transactions,
    SUM(quantity) AS total_quantity_sold
FROM walmart
GROUP BY payment_method
ORDER BY no_of_transactions DESC;
```

**Output preview – transactions and units by payment method:**

| payment_method   |   no_of_transactions |   total_quantity_sold |
|:-----------------|---------------------:|----------------------:|
| Credit card      |                 4256 |                  9567 |
| Ewallet          |                 3881 |                  8932 |
| Cash             |                 1832 |                  4984 |

## 3. Highest-rated category in each branch

```sql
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
```

**Output:** This query returns the complete grouped/ranked result set in PostgreSQL. The result can be extensive (for example, branch-level rankings or city-category combinations), so no fabricated or shortened result is substituted here.

## 4. Busiest weekday for each branch

```sql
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
```

**Output:** This query returns the complete grouped/ranked result set in PostgreSQL. The result can be extensive (for example, branch-level rankings or city-category combinations), so no fabricated or shortened result is substituted here.

## 5. Total quantity sold by payment method

```sql
SELECT
    payment_method,
    SUM(quantity) AS total_quantity_sold
FROM walmart
GROUP BY payment_method
ORDER BY total_quantity_sold DESC;
```

**Output preview – total quantity by payment method:**

| payment_method   |   total_quantity_sold |
|:-----------------|----------------------:|
| Credit card      |                  9567 |
| Ewallet          |                  8932 |
| Cash             |                  4984 |

## 6. Customer ratings by city and category

```sql
SELECT
    city,
    category,
    MIN(rating) AS min_rating,
    MAX(rating) AS max_rating,
    ROUND(AVG(rating)::numeric, 2) AS avg_rating
FROM walmart
GROUP BY city, category
ORDER BY city, category;
```

**Output:** This query returns the complete grouped/ranked result set in PostgreSQL. The result can be extensive (for example, branch-level rankings or city-category combinations), so no fabricated or shortened result is substituted here.

## 7. Revenue and estimated profit by category

```sql
SELECT
    category,
    SUM(total_amount) AS total_revenue,
    ROUND(SUM(total_amount * profit_margin)::numeric, 2) AS estimated_profit
FROM walmart
GROUP BY category
ORDER BY estimated_profit DESC;
```

**Output – revenue and estimated profit by category:**

| category               |   total_revenue |   estimated_profit |
|:-----------------------|----------------:|-------------------:|
| Fashion accessories    |        489481   |           192315   |
| Home and lifestyle     |        489250   |           192214   |
| Electronic accessories |         78175   |            30772.5 |
| Food and beverages     |         53471.3 |            21552.9 |
| Sports and travel      |         52497.9 |            20613.8 |
| Health and beauty      |         46851.2 |            18671.7 |

## 8. Most common payment method in each branch

```sql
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
```

**Output:** This query returns the complete grouped/ranked result set in PostgreSQL. The result can be extensive (for example, branch-level rankings or city-category combinations), so no fabricated or shortened result is substituted here.

## 9. Transaction distribution by sales shift

```sql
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
```

**Output – overall transaction count by shift (all branches combined):**

| sales_shift   |   transactions |
|:--------------|---------------:|
| AFTERNOON     |           4636 |
| EVENING       |           3246 |
| MORNING       |           2087 |

## 10. Top 5 branches by revenue decline (2022 vs 2023)

```sql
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
```

**Output – top five branches with the largest revenue decline:**

| branch   |   2022 |   2023 |   decline_pct |
|:---------|-------:|-------:|--------------:|
| WALM045  |   1731 |    647 |         62.62 |
| WALM047  |   2581 |   1069 |         58.58 |
| WALM098  |   2446 |   1030 |         57.89 |
| WALM033  |   2099 |    931 |         55.65 |
| WALM081  |   1723 |    850 |         50.67 |

## SQL topics demonstrated

- Aggregate functions: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`
- Grouping and sorting: `GROUP BY`, `ORDER BY`
- Date/time handling: `EXTRACT`, `TO_CHAR`, `TRIM`
- Conditional classification: `CASE`
- Window functions: `RANK() OVER`, `PARTITION BY`
- Common Table Expressions: `WITH`
- Joins, numeric casting, rounding and `NULLIF`

## PostgreSQL data-type correction used during loading

The existing database `time` column was a timestamp, while the DataFrame contained time-only values such as `13:08:00`. The column was converted to PostgreSQL `TIME`:

```sql
ALTER TABLE walmart
ALTER COLUMN time TYPE TIME
USING time::TIME;
```

## Python-to-PostgreSQL loading (safe example)

```python
import os
from sqlalchemy import create_engine, URL

# Keep credentials outside the notebook/source code (environment variables).
connection_url = URL.create(
    "postgresql+psycopg2",
    username=os.environ.get("POSTGRES_USER", "postgres"),
    password=os.environ.get("POSTGRES_PASSWORD", "YOUR_PASSWORD"),
    host="localhost",
    port=5432,
    database="walmart_db"
)
engine = create_engine(connection_url)

# Match the lowercase PostgreSQL column names
df.columns = df.columns.str.lower()

# Append records to the existing table
df.to_sql(
    name="walmart",
    con=engine,
    if_exists="append",
    index=False
)
```

**Important:** `append` adds rows and does not prevent duplicate imports. Re-running the cell may insert the same records again unless you clear the target table or implement duplicate handling. Use `replace` only when you intentionally want Pandas to drop and recreate the table.

## Key findings from the supplied dataset

- The cleaned dataset contains **9,969 transactions** across **100 branches** and **98 cities**.
- **Credit card** has the highest transaction count (4,256), followed by Ewallet (3,881) and Cash (1,832).
- **Fashion accessories** has the highest revenue (489,480.90), narrowly ahead of Home and lifestyle (489,250.06).
- **Afternoon** is the busiest overall sales shift with 4,636 transactions.
- **WALM045** has the largest percentage revenue decline between 2022 and 2023 among branches with revenue in both years (62.62%).

## Repository structure

```text
Walmart_Analysis/
├── data/
│   └── Walmart.csv                              # Raw Kaggle dataset (10,051 records)
├── Sql/
│   ├── walmart_db_analysis.sql                  # Development SQL queries
│   └── walmart_sales_analysis_documented.sql    # Documented SQL analysis
├── Walmart_Sales_Analysis.ipynb                 # Python cleaning and analysis notebook
├── walmart_data_analysis.csv                    # Cleaned dataset (9,969 records)
├── .env.example                                 # Database environment variable template
├── .gitignore                                   # Git ignore rules
├── requirements.txt                             # Python dependencies
└── README.md                                    # Project documentation
```

## How to run

1. Download the dataset from Kaggle and place `Walmart.csv` in the `data/` directory.
2. Install dependencies: `pip install -r requirements.txt`.
3. Configure your local PostgreSQL credentials by copying `.env.example` to `.env` or setting environment variables.
4. Run the notebook cells for cleaning, feature engineering, and database loading.
5. Create the PostgreSQL database `walmart_db` and load the cleaned data into a table named `walmart`.
6. Run the SQL scripts in PostgreSQL / pgAdmin (`Sql/walmart_sales_analysis_documented.sql`).

## Limitations and future improvements

- Add visualisations or a dashboard in a future iteration; they are not part of the current project.
- Add automated duplicate-safe database loading.
- Add deeper time-based and branch-level comparisons.

## Project files

- `Walmart_Sales_Analysis.ipynb` – Python cleaning, feature engineering and tabular analysis.
- `Sql/walmart_sales_analysis_documented.sql` – documented PostgreSQL queries.
- `Sql/walmart_db_analysis.sql` – development SQL queries.
- `data/Walmart.csv` – source dataset (download separately from Kaggle).
- `walmart_data_analysis.csv` – cleaned and feature-engineered dataset.

## Author

**Mazhar Akhtar Ansari**
- GitHub: [@mazharakhtar05](https://github.com/mazharakhtar05)

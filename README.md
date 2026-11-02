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

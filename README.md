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


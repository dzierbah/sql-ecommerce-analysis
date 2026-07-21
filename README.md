# E-commerce Sales Analysis in SQL (Olist)

SQL analysis of roughly 100k orders from Olist, a Brazilian e-commerce marketplace, run in PostgreSQL. 20+ queries covering basic KPIs, cohort retention, Pareto analysis, and market basket analysis.

## Dataset

[Olist Brazilian E-commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) — 8 tables, ~100k orders (2016-2018).

![Data model](images/erd.png)

## Key findings

1. Delivery time drives review scores. Orders delivered within 7 days average 4.42; orders taking 30+ days average 2.26.
   ![Delivery time vs review score](images/03_Q4_delivery_time_vs_score.png)
2. Most customers buy once. 97% never return, and monthly cohorts from 2017 held steady at a 4-5% return rate.
3. Revenue concentration is moderate: about 45% of customers generate 80% of revenue, short of a sharp 80/20 split.
4. Baskets stick to one category — just 0.75% of orders mix two.
5. Growth came from volume, not price. Revenue peaked in November 2017 (Black Friday, +52% MoM) while AOV held flat around 125-150.

## Project structure

| Path | Contents |
| --- | --- |
| `sql/00_create_schema.sql` | Creates the database schema and tables for the Olist dataset |
| `sql/02_basics.sql` | Basic KPI analyses: orders, revenue, AOV, categories, payments, and geography |
| `sql/03_joins_and_aggregations.sql` | Multi-table analyses: sellers, delivery performance, multi-item orders, and review scores |
| `sql/04_window_functions.sql` | Window-function analyses: MoM revenue growth, cumulative revenue, rankings, and customer spend quartiles |
| `sql/05_business_analysis.sql` | Business-focused analyses: repeat customers, cohort retention, Pareto concentration, and basket analysis |
| `results/` | Text outputs for each query, named after the corresponding business question |

## How to reproduce

1. Create a PostgreSQL database and run `00_create_schema.sql` to create the required tables.
2. Load the 8 CSVs into `kraw.*` tables using pgAdmin Import/Export (Header: ON)
3. Run the analysis SQL files in order: `02_basics.sql`, `03_joins_and_aggregations.sql`, `04_window_functions.sql`, and `05_business_analysis.sql`.
4. Compare the results in `results/` with the included output files.

## Notes on data quality

- Revenue = product price excl. freight; payment analyses use payment_value
- Only `delivered` orders in sales analyses (exceptions noted per query)
- 2016 months and the final month are incomplete and excluded from trend interpretation

Related project: I visualize this dataset in Power BI [here](link).
# E-commerce Lakehouse on Databricks

An end-to-end data pipeline on Databricks Free Edition. It takes three months of messy e-commerce CSVs through bronze, silver and gold Delta tables with PySpark, and models them as a star schema for BI.

**Stack:** Databricks, PySpark, Spark SQL, Delta Lake, Unity Catalog, Genie, AI/BI Dashboards, Lakeflow Jobs

| Order lines | Orders | Customers | Products | Net revenue |
|---:|---:|---:|---:|---:|
| 183,378 | 104,756 | 299,700 | 50,000 | ₹3.41 billion |

## Architecture

```mermaid
flowchart LR
  A[Raw CSVs<br/>Unity Catalog volume] --> B[Bronze<br/>raw + load metadata]
  B --> C[Silver<br/>cleaned and typed]
  C --> D[Gold<br/>star schema]
  D --> E[Genie]
  D --> F[AI/BI dashboard]
```

- **Bronze** loads each file with an explicit schema, and adds the source file path and load time.
- **Silver** fixes the data quality problems listed below.
- **Gold** adds business logic: net amounts, conversion to INR, customer regions and calendar attributes.

## Data model

```mermaid
erDiagram
  gld_dim_date ||--o{ gld_fact_order_items : date_id
  gld_dim_products ||--o{ gld_fact_order_items : product_id
  gld_dim_customers ||--o{ gld_fact_order_items : customer_id
  gld_fact_order_items {
    int date_id
    string transaction_id
    int seq_no
    string product_id
    string customer_id
    string channel
    int quantity
    double net_amount
    bigint net_amount_inr
  }
```

The fact table has one row per order line (`transaction_id` + `seq_no`).

## Data quality problems fixed

| Table | Problem | Fix |
|---|---|---|
| Order items | 33,138 quantities written as `Two` | Mapped to 2, cast to integer |
| Order items | 22,123 prices with a `$` sign | Stripped, cast to double |
| Products | 15,026 misspelled materials (`Coton`, `Alumium`, `Ruber`) | Corrected |
| Products | Weights like `305g`, lengths like `22,2` | Parsed to numbers |
| Products | 659 negative rating counts | Converted to positive |
| Customers | 300 rows with no customer ID | Dropped |
| Customers | 29,964 missing phone numbers | Set to `Not Available` |
| Brands | Stray symbols and spaces, inconsistent category codes | Cleaned and mapped to one code |
| Calendar | 3 duplicated dates, negative week numbers, mixed-case day names (`friday`, `FRIDAY`) | Deduplicated, corrected, casing normalized |

## Insights with Genie

Genie answers plain-English questions over the gold tables and shows the SQL it wrote. I asked:

> What percentage of customers placed more than one order, and what share of revenue in INR did they generate?

**Repeat customers are 16.34% of buyers but bring in 29.17% of revenue**, about ₹994 million of ₹3.41 billion.

<img src="docs/screenshots/genie.png" alt="Genie answer with generated SQL and two donut charts: repeat customers are 16.34% of customers and 29.17% of revenue" width="700">

[`sql/03_genie_questions.sql`](sql/03_genie_questions.sql) has more questions, each with a hand-written query for checking Genie's answer.

## Dashboard

The dashboard reads from one denormalized view: [view](sql/01_fact_transactions_denorm.sql), [chart queries](sql/02_dashboard_queries.sql). Revenue uses `net_amount_inr`, because the orders are in seven currencies and `net_amount` can't be added across them.

The charts cross-filter each other. This view shows revenue by category for a single day-and-hour cell selected in the heatmap:

<img src="docs/screenshots/revenue_by_category_filtered.png" alt="Bar chart of net revenue in INR by category for one selected day-and-hour cell, with Electronics far ahead at about 6.8 million" width="700">

Electronics leads there and across the full three months:

| Category | Net revenue (₹ million) | Share |
|---|---:|---:|
| Electronics | 2,582.2 | 75.8% |
| Home & Kitchen | 473.6 | 13.9% |
| Apparel | 130.5 | 3.8% |
| Sports & Outdoors | 86.9 | 2.6% |
| Beauty & Personal Care | 52.7 | 1.5% |
| Toys & Games | 41.7 | 1.2% |
| Books | 25.0 | 0.7% |
| Grocery | 14.3 | 0.4% |

- Electronics earns that 75.8% from only 18% of order lines.
- An average weekend day brings in about 23% more than an average weekday.
- Mobile brings in more than the website: ₹1.90 billion against ₹1.51 billion.

## Orchestration

The pipeline is defined as a Lakeflow Job with one task per notebook, running on serverless compute. Dimensions and facts are independent, so they run as two parallel chains.

```mermaid
flowchart LR
  A[dim_bronze] --> B[dim_silver] --> C[dim_gold]
  D[fact_bronze] --> E[fact_silver] --> F[fact_gold]
```

| Task | Depends on | Writes |
|---|---|---|
| `dim_bronze` | none | Raw brands, category, products, customers and calendar tables |
| `dim_silver` | `dim_bronze` | Cleaned versions of the same five tables |
| `dim_gold` | `dim_silver` | `gld_dim_products`, `gld_dim_customers`, `gld_dim_date` |
| `fact_bronze` | none | `brz_order_items` |
| `fact_silver` | `fact_bronze` | `slv_order_items` |
| `fact_gold` | `fact_silver` | `gld_fact_order_items` |

- **Failure handling:** each layer runs only if the one before it succeeds, so a failure stops the steps after it.
- **Safe reruns:** every table is written in overwrite mode, so rerunning never creates duplicates.
- **Job as code:** tasks, dependencies and a daily 11:00 UTC schedule are version-controlled in [`resources/ecommerce_pipeline.job.yml`](resources/ecommerce_pipeline.job.yml).

## Repository layout

```
setup/                         catalog and schemas
medallion_processing_dim/      bronze, silver, gold for dimensions
medallion_processing_fact/     bronze, silver, gold for order items
sql/                           dashboard view, chart queries, Genie checks
resources/, databricks.yml     job definition
docs/screenshots/              Genie and dashboard screenshots
```

## Run it

1. Download the project data from the [source](https://codebasics.io/resources/databrick-mini-course-end-to-end-project).
2. Run `setup/setup_catalog.ipynb`.
3. Create the volume with `CREATE SCHEMA ecommerce.source_data; CREATE VOLUME ecommerce.source_data.raw;` and upload the contents of `ecomm-raw-data` to it.
4. Run the pipeline with `databricks bundle deploy` and `databricks bundle run ecommerce_pipeline`.
5. Run `sql/01_fact_transactions_denorm.sql`, which the dashboard and Genie space read from.

## Credit

Built while following the [codebasics Databricks tutorial](https://www.youtube.com/watch?v=761SQ9Hxbic), which provided the dataset and the base pipeline design. 

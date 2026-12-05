# Sprint 4 – Advanced BigQuery & Analytics Engineering

## Project Description

This project is part of the Data Analytics Bootcamp at IT Academy – Barcelona Activa.
The main objective of this sprint is to develop advanced SQL and BigQuery skills, focusing on data storage optimization, analytical queries, data transformation, automation, and business intelligence.
Throughout the project, I worked with the Medallion Architecture (Bronze, Silver, and Gold layers), transforming data into meaningful business insights while considering data quality, query performance, and cost optimization.

## Project Content

The project is divided into three levels, including 11 practical exercises.

### Level 1 – Storage Optimization and Performance

- Analysis of non-optimized tables.
- Generation of recent data using Mocking Data.
- Table optimization using Partitioning and Clustering.
- Query performance comparison using Benchmark and Dry Run.
- Calculation of estimated data processing savings.
- Creation and use of Materialized Views.

**Skills developed:**

Understanding storage optimization, query performance, data processing costs, and efficient data architecture in BigQuery.

### Level 2 – Advanced Analytical SQL

- VIP customer profiling using Common Table Expressions (CTEs).
- Daily sales trend analysis using LAG().
- Calculation of Day-over-Day percentage growth.
- Year-to-Date (YTD) running totals.
- Customer loyalty and purchasing behavior analysis.
- Advanced filtering using ROW_NUMBER() and QUALIFY.

**Skills developed:**

Advanced SQL querying, window functions, aggregated metrics, customer segmentation, time-series analysis, and business-oriented data analysis.

### Level 3 – Analytics Engineering and Automation

- Unnesting arrays using CROSS JOIN UNNEST().
- Data flattening and denormalization.
- Integration of transaction data with the product catalog.
- Creation of a Top 5 best-selling products ranking.
- Creation of persistent User-Defined Functions (UDFs).
- Configuration of Scheduled Queries.
- Creation of an interactive sales performance dashboard.

**Skills developed:**

Data transformation, reusable SQL functions, pipeline automation concepts, data modeling, and business intelligence.

## Business Intelligence Dashboard

As the final part of the project, I created an interactive dashboard called **Sales Performance Monitor** using Google Data Studio (formerly Looker Studio), connected directly to BigQuery.

The dashboard includes:

- Total revenue including VAT.
- Unique transactions.
- Average order value.
- Daily sales trends.
- Best-selling products ranking.
- Revenue heatmap.
- VAT calculation.
- Interactive date range filter.

Revenue metrics are calculated using catalog product prices, including VAT, as specified in the exercise requirements.

## Key Results

- Approximately 39.07% reduction in estimated data processing through partitioning.
- Reuse of precomputed results through Materialized Views.
- Transformation of nested transaction data into a business-ready flat table.
- Centralization of VAT calculation through a reusable SQL function.
- Development of an interactive business intelligence dashboard.

The Scheduled Query configuration was prepared and validated. However, automatic execution could not be activated due to billing restrictions in the BigQuery Sandbox environment.

## Tools and Technologies

- Google BigQuery
- Google Cloud Platform (GCP)
- GoogleSQL
- Google Data Studio (formerly Looker Studio)
- Medallion Architecture
- GitHub

## Author

**Denys Geanina Doros Curti**

Data Analytics Student
IT Academy – Barcelona Activa
This project is part of my learning journey towards becoming a Data Analyst, developing practical skills in SQL, data analysis, data transformation, and business intelligence.

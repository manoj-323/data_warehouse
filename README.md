# Data Warehouse Project

<div align="center">

<img src="https://img.shields.io/badge/Snowflake-Data%20Warehouse-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white"/>
<img src="https://img.shields.io/badge/Data%20Vault-2.0-blue?style=for-the-badge"/>
<img src="https://img.shields.io/badge/Architecture-Medallion-orange?style=for-the-badge"/>
<img src="https://img.shields.io/badge/SQL-Snowflake_SQL-darkblue?style=for-the-badge"/>
<img src="https://img.shields.io/badge/Modeling-Star%20Schema-success?style=for-the-badge"/>

</div>

A modern Snowflake-based data warehouse project implementing **two parallel enterprise architectures** over the same multi-source sales dataset:

* **Medallion Architecture**
  Bronze → Silver → Gold

* **Data Vault 2.0**
  Staging → Raw Vault → Business Vault → Information Layer

The project demonstrates how both approaches solve different problems in modern analytical systems.

| Architecture       | Primary Focus                                                    |
| ------------------ | ---------------------------------------------------------------- |
| **Medallion**      | Layered data refinement and analytics delivery                   |
| **Data Vault 2.0** | Enterprise integration, scalability, and historical traceability |


# 🏗️ Architecture Overview

## Medallion Architecture

![Medallion Architecture](medallion/images/architecture.png)


## Data Vault 2.0 Architecture

![Data Vault Architecture](data_vault/images/architecture.png)

# 🎯 Project Goals

This project was built to explore and compare modern warehouse design methodologies while implementing:

* Multi-source data integration
* End-to-end Snowflake warehouse development
* Medallion architecture patterns
* Data Vault 2.0 modeling
* Historical data tracking
* Star schema design
* PIT and Bridge optimization
* Data quality validation
* Metadata-driven warehousing concepts


# 📂 Repository Structure

This is a abstract structure.

```text
data_warehouse/
│
├── init_database.sql
│
├── docs/
│   ├── data_catalog.md
│   └── naming_conventions.md
│
├── medallion/
│   ├── bronze/
│   ├── silver/
│   ├── gold/
│   ├── tests/
│   └── README.md
│
└── data_vault/
    ├── staging/
    ├── raw_vault/
    ├── business_vault/
    ├── information_layer/
    ├── tests/
    └── README.md
```


# ⚙️ Technology Stack

| Component            | Technology                   |
| -------------------- | ---------------------------- |
| Cloud Data Warehouse | Snowflake                    |
| SQL Engine           | Snowflake SQL                |
| Data Modeling        | Star Schema + Data Vault 2.0 |
| Data Sources         | CSV Files                    |
| Transformation Logic | SQL Stored Procedures        |
| Historical Tracking  | Insert-only Satellites       |
| Change Detection     | HASH_DIFF (MD5)              |


# 📁 Source Systems

The warehouse integrates data from two independent source systems.

| Source System | Description                                        |
| ------------- | -------------------------------------------------- |
| CRM           | Customer, product, and sales transaction data      |
| ERP           | Demographics, geography, and product category data |

## Source Files

| File                | Purpose                       |
| ------------------- | ----------------------------- |
| `cust_info.csv`     | Customer master data          |
| `prd_info.csv`      | Product master data           |
| `sales_details.csv` | Sales transactions            |
| `loc_a101.csv`      | Customer location and country |
| `cust_az12.csv`     | Customer demographics         |
| `px_cat_g1v2.csv`   | Product category hierarchy    |


# 🗄️ Data Warehouse Layers

| Schema                 | Purpose                        |
| ---------------------- | ------------------------------ |
| `STAGING`              | File stage and ingestion setup |
| `MEDALLION_BRONZE`     | Raw ingested data              |
| `MEDALLION_SILVER`     | Cleansed and standardized data |
| `MEDALLION_GOLD`       | Analytics-ready star schema    |
| `DV_STAGING`           | Hash-key staging layer         |
| `DV_RAW_VAULT`         | Hubs, Links, Satellites        |
| `DV_BUSINESS_VAULT`    | PIT and Bridge tables          |
| `DV_INFORMATION_LAYER` | Reporting star schema          |


# ⚖️ Architecture Comparison

| Area                | Medallion      | Data Vault 2.0            |
| ------------------- | -------------- | ------------------------- |
| Design Pattern      | Layer-based    | Entity-based              |
| Historical Tracking | Reload-based   | Insert-only               |
| Auditability        | Basic metadata | Full lineage              |
| Modeling Style      | Star Schema    | Hub / Link / Satellite    |
| Analytics Readiness | Direct         | Through Information Layer |
| Best Use Case       | BI & reporting | Enterprise integration    |


# 🚀 Setup & Execution

## Prerequisites

| Requirement    | Value            |
| -------------- | ---------------- |
| Snowflake Role | `ACCOUNTADMIN`   |
| Warehouse      | `COMPUTE_WH`     |
| Database       | `DATA_WAREHOUSE` |


## Step 1: Initialize Database

```sql
-- Creates database, schemas, stage, and file format
-- WARNING: Drops existing DATA_WAREHOUSE database

@data_warehouse/init_database.sql
```

## Step 2: Upload Source Files

Upload via SnowSQL or Snowsight UI to the internal stage.

```sql
PUT file:///path/to/cust_info.csv      @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;

PUT file:///path/to/prd_info.csv       @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;

PUT file:///path/to/sales_details.csv  @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;

PUT file:///path/to/loc_a101.csv       @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;

PUT file:///path/to/cust_az12.csv      @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;

PUT file:///path/to/px_cat_g1v2.csv    @DATA_WAREHOUSE.STAGING.CSV_STAGE/ AUTO_COMPRESS=FALSE;
```


# 🥉 Medallion Pipeline Execution

```sql
-- Bronze Layer
@data_warehouse/medallion/bronze/ddl_bronze.sql

@data_warehouse/medallion/bronze/proc_load_bronze.sql
CALL DATA_WAREHOUSE.MEDALLION_BRONZE.LOAD_BRONZE();

-- Silver Layer
@data_warehouse/medallion/silver/ddl_silver.sql

@data_warehouse/medallion/silver/proc_load_silver.sql
CALL DATA_WAREHOUSE.MEDALLION_SILVER.LOAD_SILVER();

-- Gold Layer
@data_warehouse/medallion/gold/ddl_gold.sql

-- Quality Checks
@data_warehouse/medallion/tests/quality_checks_silver.sql
@data_warehouse/medallion/tests/quality_checks_gold.sql
```


# 🛰️ Data Vault 2.0 Pipeline Execution

```sql
-- Raw Vault
@data_warehouse/data_vault/raw_vault/ddl_raw_vault.sql

-- Staging Layer
@data_warehouse/data_vault/staging/ddl_staging.sql

@data_warehouse/data_vault/staging/proc_load_staging.sql
CALL DATA_WAREHOUSE.DV_STAGING.LOAD_DV_STAGING();

-- Raw Vault Load
@data_warehouse/data_vault/raw_vault/proc_load_raw_vault.sql
CALL DATA_WAREHOUSE.DV_RAW_VAULT.LOAD_RAW_VAULT();

-- Business Vault
@data_warehouse/data_vault/business_vault/ddl_business_vault.sql

@data_warehouse/data_vault/business_vault/initial_load_business_vault.sql

@data_warehouse/data_vault/business_vault/proc_load_business_vault.sql

-- Information Layer
@data_warehouse/data_vault/information_layer/ddl_information_layer.sql

@data_warehouse/data_vault/information_layer/ddl_fact_views.sql

-- Quality Checks
@data_warehouse/data_vault/tests/quality_checks_data_vault.sql
```


# 🔍 Data Quality Validation

Validation scripts are included for both architectures.

## Medallion Checks

* Duplicate validation
* Referential integrity
* Standardized values
* Sales consistency checks
* Date validation

## Data Vault Checks

* Hub uniqueness
* Link referential integrity
* Satellite uniqueness
* PIT consistency
* Bridge consistency
* Information layer surrogate key validation


# 📘 Documentation

| File                         | Description                                  |
| ---------------------------- | -------------------------------------------- |
| `docs/data_catalog.md`       | Business Vault and Information Layer catalog |
| `docs/naming_conventions.md` | Naming standards and acronyms                |
| `medallion/README.md`        | Detailed Medallion implementation            |
| `data_vault/README.md`       | Detailed Data Vault 2.0 implementation       |


# 📚 Learning Outcomes

This project helped strengthen understanding of:

* Enterprise warehouse architecture
* Data Vault 2.0 modeling
* Medallion architecture patterns
* Historical data management
* Multi-source integration
* Dimensional modeling
* Snowflake warehouse implementation


# 🔮 Future Improvements

Potential future enhancements:

* Incremental CDC ingestion
* Snowflake Streams & Tasks
* dbt transformations
* Airflow orchestration
* Automated metadata lineage
* CI/CD integration
* Performance benchmarking
* SCD handling in Information Layer


# 👨‍💻 Author

Manoj Kumar

B.Tech AI/ML • Data Engineering Enthusiast
Snowflake • Data Vault 2.0 • Modern Data Warehousing

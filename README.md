# Data Warehouse Project

A Snowflake-based data warehouse implementing two parallel architectures — **Medallion (Bronze/Silver/Gold)** and **Data Vault 2.0** — over the same source data from CRM and ERP systems.

## Project Structure

```
data_warehouse/
├── init_database.sql                              # Database, schemas, stage, file format
├── docs/
│   ├── data_catalog.md                            # Gold & Business Vault table catalog
│   └── naming_conventions.md                      # Naming standards for both architectures
├── medallion/                                     # ── Medallion Architecture ──
│   ├── README.md
│   ├── bronze/
│   │   ├── ddl_bronze.sql                         # 6 raw tables mirroring CSV structure
│   │   └── proc_load_bronze.sql                   # COPY INTO from @CSV_STAGE
│   ├── silver/
│   │   ├── ddl_silver.sql                         # 6 cleansed tables with dwh_create_date
│   │   └── proc_load_silver.sql                   # Dedup, trim, standardize, date conversion
│   ├── gold/
│   │   └── ddl_gold.sql                           # DIM_CUSTOMERS, DIM_PRODUCTS, FACT_SALES views
│   └── tests/
│       ├── quality_checks_silver.sql              # PK, spaces, dates, sales consistency
│       └── quality_checks_gold.sql                # Surrogate key uniqueness, referential integrity
└── data_vault/                                    # ── Data Vault 2.0 Architecture ──
    ├── README.md
    ├── staging/
    │   ├── ddl_staging.sql                         # 6 staging tables with hash keys + DV metadata
    │   └── proc_load_staging.sql                   # COPY INTO temp → INSERT with MD5 hash keys
    ├── raw_vault/
    │   ├── ddl_raw_vault.sql                       # 4 Hubs, 2 Links, 6 Satellites
    │   └── proc_load_raw_vault.sql                 # Insert-only load with hash-diff delta detection
    ├── business_vault/
    │   ├── ddl_business_vault.sql                  # 2 PIT tables + 1 Bridge table
    │   ├── initial_load_business_vault.sql         # One-time historical backfill of PIT & Bridge
    │   └── proc_load_business_vault.sql            # Incremental daily load procedure
    ├── information_layer/
    │   ├── ddl_information_layer.sql               # DIM_CUSTOMERS, DIM_PRODUCTS, DIM_DATE views
    │   └── ddl_fact_views.sql                      # FACT_SALES view (depends on dims + bridge)
    └── tests/
        └── quality_checks_data_vault.sql           # Hub uniqueness, link RI, satellite/PIT/bridge/info layer checks
```

## Prerequisites

| Requirement       | Value                |
|--------------------|----------------------|
| Snowflake Role     | `ACCOUNTADMIN`       |
| Warehouse          | `COMPUTE_WH`        |
| Database           | `DATA_WAREHOUSE`     |

## Source Data

Six CSV files from two source systems:

| Source | File              | Description                        |
|--------|-------------------|------------------------------------|
| CRM    | `cust_info.csv`   | Customer master data               |
| CRM    | `prd_info.csv`    | Product master data                |
| CRM    | `sales_details.csv`| Sales transaction records          |
| ERP    | `loc_a101.csv`    | Customer location/country          |
| ERP    | `cust_az12.csv`   | Customer demographics (DOB, gender)|
| ERP    | `px_cat_g1v2.csv` | Product category hierarchy         |

## Setup & Execution

### Step 1: Initialize Database

```sql
-- Run the init script (creates DB, 7 schemas, internal stage, file format)
-- WARNING: Drops existing DATA_WAREHOUSE database
@data_warehouse/init_database.sql
```

### Step 2: Upload CSV Files

Upload via SnowSQL or Snowsight UI to the internal stage:

```sql
PUT file:///path/to/cust_info.csv      @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_crm/ AUTO_COMPRESS=FALSE;
PUT file:///path/to/prd_info.csv       @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_crm/ AUTO_COMPRESS=FALSE;
PUT file:///path/to/sales_details.csv  @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_crm/ AUTO_COMPRESS=FALSE;
PUT file:///path/to/loc_a101.csv       @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_erp/ AUTO_COMPRESS=FALSE;
PUT file:///path/to/cust_az12.csv      @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_erp/ AUTO_COMPRESS=FALSE;
PUT file:///path/to/px_cat_g1v2.csv    @DATA_WAREHOUSE.STAGING.CSV_STAGE/source_erp/ AUTO_COMPRESS=FALSE;
```

### Step 3A: Medallion Architecture

```sql
-- 1. Create bronze tables
@data_warehouse/medallion/bronze/ddl_bronze.sql

-- 2. Load bronze from stage
@data_warehouse/medallion/bronze/proc_load_bronze.sql
CALL DATA_WAREHOUSE.MEDALLION_BRONZE.LOAD_BRONZE();

-- 3. Create silver tables
@data_warehouse/medallion/silver/ddl_silver.sql

-- 4. Load silver (cleanse & transform)
@data_warehouse/medallion/silver/proc_load_silver.sql
CALL DATA_WAREHOUSE.MEDALLION_SILVER.LOAD_SILVER();

-- 5. Create gold views (star schema)
@data_warehouse/medallion/gold/ddl_gold.sql

-- 6. Run quality checks
@data_warehouse/medallion/tests/quality_checks_silver.sql
@data_warehouse/medallion/tests/quality_checks_gold.sql
```

### Step 3B: Data Vault 2.0 Architecture

```sql
-- 1. Create raw vault tables (hubs, links, satellites)
@data_warehouse/data_vault/raw_vault/ddl_raw_vault.sql

-- 2. Create staging tables
@data_warehouse/data_vault/staging/ddl_staging.sql

-- 3. Create staging load procedure & run it
@data_warehouse/data_vault/staging/proc_load_staging.sql
CALL DATA_WAREHOUSE.DV_STAGING.LOAD_DV_STAGING();

-- 4. Create raw vault load procedure & run it
@data_warehouse/data_vault/raw_vault/proc_load_raw_vault.sql
CALL DATA_WAREHOUSE.DV_RAW_VAULT.LOAD_RAW_VAULT();

-- 5. Create business vault tables (PIT + Bridge)
@data_warehouse/data_vault/business_vault/ddl_business_vault.sql

-- 6. Initial backfill of PIT & Bridge from raw vault
@data_warehouse/data_vault/business_vault/initial_load_business_vault.sql

-- 7. Create incremental BV load procedure (for future daily loads)
@data_warehouse/data_vault/business_vault/proc_load_business_vault.sql

-- 8. Create information layer dimension views
@data_warehouse/data_vault/information_layer/ddl_information_layer.sql

-- 9. Create information layer fact view
@data_warehouse/data_vault/information_layer/ddl_fact_views.sql

-- 10. Run quality checks
@data_warehouse/data_vault/tests/quality_checks_data_vault.sql
```

## Schema Overview

| Schema             | Architecture | Purpose                                         |
|--------------------|--------------|--------------------------------------------------|
| `STAGING`          | Shared       | Internal stage (`CSV_STAGE`) and file format     |
| `MEDALLION_BRONZE` | Medallion    | Raw ingested data, no transformations            |
| `MEDALLION_SILVER` | Medallion    | Cleansed, standardized, deduplicated data        |
| `MEDALLION_GOLD`   | Medallion    | Star schema views (dimensions + fact)            |
| `DV_STAGING`       | Data Vault   | Staging with hash keys and load metadata         |
| `DV_RAW_VAULT`     | Data Vault   | Hubs, links, and satellites                      |
| `DV_BUSINESS_VAULT`| Data Vault   | PIT tables and Bridge table (query performance) |
| `DV_INFORMATION_LAYER` | Data Vault | Star schema views (dimensions + fact)       |

## Architecture Comparison

| Aspect              | Medallion                          | Data Vault 2.0                          |
|----------------------|------------------------------------|-----------------------------------------|
| Paradigm             | Layer-based (Bronze/Silver/Gold)   | Entity-based (Hub/Link/Satellite)       |
| History Tracking     | Full refresh (truncate + reload)   | Insert-only with hash-diff delta        |
| Auditability         | DWH_CREATE_DATE per row            | LOAD_TIMESTAMP + RECORD_SOURCE + HASH_DIFF |
| Schema Design        | Star Schema (Gold)                 | Hub/Link/Satellite (Raw) + PIT/Bridge (BV) + Star (Info Layer) |
| Best For             | Simple, fast analytics             | Auditability, multi-source integration  |

# Medallion Architecture

A three-layer data pipeline: **Bronze** (raw) → **Silver** (cleansed) → **Gold** (business-ready star schema).


## High Level Architecture
![Warehouse Architecture](Images/architecture.png)

## Integration Model
![Data Integration Model](Images/data_integration.png)

## Data Flow

```
@CSV_STAGE (6 CSVs)
    │
    ▼  COPY INTO (full refresh)
┌──────────────────────────┐
│  MEDALLION_BRONZE        │   Raw data, no transformations
│  ├─ CRM_CUST_INFO        │   Source: cust_info.csv
│  ├─ CRM_PRD_INFO         │   Source: prd_info.csv
│  ├─ CRM_SALES_DETAILS    │   Source: sales_details.csv
│  ├─ ERP_LOC_A101         │   Source: loc_a101.csv
│  ├─ ERP_CUST_AZ12        │   Source: cust_az12.csv
│  └─ ERP_PX_CAT_G1V2      │   Source: px_cat_g1v2.csv
└──────────────────────────┘
    │
    ▼  INSERT INTO (truncate + transform)
┌──────────────────────────┐
│  MEDALLION_SILVER        │   Cleansed, standardized, deduplicated
│  ├─ CRM_CUST_INFO        │   + dedup by CST_ID, gender/marital standardized
│  ├─ CRM_PRD_INFO         │   + CAT_ID derived, PRD_KEY split, SCD2 end dates
│  ├─ CRM_SALES_DETAILS    │   + INT dates → DATE, sales/price recalculated
│  ├─ ERP_LOC_A101         │   + CID cleaned, country codes expanded
│  ├─ ERP_CUST_AZ12        │   + NAS prefix stripped, gender standardized
│  └─ ERP_PX_CAT_G1V2      │   + pass-through (already clean)
└──────────────────────────┘
    │
    ▼  Views (JOIN silver tables)
┌──────────────────────────┐
│  MEDALLION_GOLD          │   Star Schema
│  ├─ DIM_CUSTOMERS        │   CRM customers + ERP demographics + ERP location
│  ├─ DIM_PRODUCTS         │   CRM products + ERP categories (current only)
│  └─ FACT_SALES           │   Sales joined to dimension surrogate keys
└──────────────────────────┘
```

## Layer Details

### Bronze Layer

**Purpose:** Raw ingestion from CSV files with zero transformations. Tables mirror the exact CSV column structure.

| Table                | Source File          | Columns |
|----------------------|----------------------|---------|
| `CRM_CUST_INFO`     | `cust_info.csv`      | CST_ID, CST_KEY, CST_FIRSTNAME, CST_LASTNAME, CST_MARITAL_STATUS, CST_GNDR, CST_CREATE_DATE |
| `CRM_PRD_INFO`      | `prd_info.csv`       | PRD_ID, PRD_KEY, PRD_NM, PRD_COST, PRD_LINE, PRD_START_DT, PRD_END_DT |
| `CRM_SALES_DETAILS` | `sales_details.csv`  | SLS_ORD_NUM, SLS_PRD_KEY, SLS_CUST_ID, SLS_ORDER_DT, SLS_SHIP_DT, SLS_DUE_DT, SLS_SALES, SLS_QUANTITY, SLS_PRICE |
| `ERP_LOC_A101`      | `loc_a101.csv`       | CID, CNTRY |
| `ERP_CUST_AZ12`     | `cust_az12.csv`      | CID, BDATE, GEN |
| `ERP_PX_CAT_G1V2`   | `px_cat_g1v2.csv`    | ID, CAT, SUBCAT, MAINTENANCE |

**Load Method:** `CALL MEDALLION_BRONZE.LOAD_BRONZE()` — truncates all tables, then `COPY INTO` from internal stage.

### Silver Layer

**Purpose:** Cleansed, standardized, and deduplicated data. Every table adds a `DWH_CREATE_DATE` metadata column.

**Transformations Applied:**

| Table                | Key Transformations |
|----------------------|---------------------|
| `CRM_CUST_INFO`     | Dedup by CST_ID (keep latest), TRIM names, marital status `S/M` → `Single/Married`, gender `F/M` → `Female/Male` |
| `CRM_PRD_INFO`      | Split PRD_KEY into CAT_ID (first 5 chars) + product key, NULL cost → 0, product line codes expanded (`M` → `Mountain`, etc.), SCD2 end dates via LEAD() |
| `CRM_SALES_DETAILS` | INT dates (YYYYMMDD) → DATE type, sales recalculated when inconsistent (`qty * price`), price corrected when negative/null |
| `ERP_CUST_AZ12`     | Strip `NAS` prefix from CID, future birthdates → NULL, gender standardized |
| `ERP_LOC_A101`      | Remove dashes from CID, country codes expanded (`DE` → `Germany`, `US/USA` → `United States`) |
| `ERP_PX_CAT_G1V2`   | Pass-through (no transformations needed) |

**Load Method:** `CALL MEDALLION_SILVER.LOAD_SILVER()` — truncates, transforms, inserts.

### Gold Layer

**Purpose:** Business-ready star schema exposed as **views** over silver tables. No physical tables — always reflects current silver data.

| View              | Type      | Source Tables (Silver)                                  | Join Keys |
|-------------------|-----------|----------------------------------------------------------|-----------|
| `DIM_CUSTOMERS`   | Dimension | CRM_CUST_INFO + ERP_CUST_AZ12 + ERP_LOC_A101           | CST_KEY = CID |
| `DIM_PRODUCTS`    | Dimension | CRM_PRD_INFO + ERP_PX_CAT_G1V2                         | CAT_ID = ID, filtered to current (PRD_END_DT IS NULL) |
| `FACT_SALES`      | Fact      | CRM_SALES_DETAILS + DIM_PRODUCTS + DIM_CUSTOMERS        | SLS_PRD_KEY = PRODUCT_NUMBER, SLS_CUST_ID = CUSTOMER_ID |

### Data Model
![Final Data Model Star Schema](images/data_model.png)

## Quality Checks

| Script                        | Validates                                                              |
|-------------------------------|------------------------------------------------------------------------|
| `tests/quality_checks_silver.sql` | PK uniqueness, no trailing spaces, standardized values, valid date ranges, sales = qty * price |
| `tests/quality_checks_gold.sql`   | Surrogate key uniqueness (DIM_CUSTOMERS, DIM_PRODUCTS), referential integrity (FACT_SALES → dimensions) |

**Expected result for all checks:** Zero rows returned.

## Execution Order

```
1. ddl_bronze.sql          →  Create bronze tables
2. proc_load_bronze.sql    →  Create procedure
3. CALL LOAD_BRONZE()      →  Load from stage
4. ddl_silver.sql          →  Create silver tables
5. proc_load_silver.sql    →  Create procedure
6. CALL LOAD_SILVER()      →  Transform bronze → silver
7. ddl_gold.sql            →  Create gold views
8. quality_checks_silver   →  Validate silver
9. quality_checks_gold     →  Validate gold
```

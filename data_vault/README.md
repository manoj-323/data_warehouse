# Data Vault 2.0 Architecture

A hub-and-spoke model implementing **Staging** → **Raw Vault** (Hubs, Links, Satellites) → **Business Vault** (PIT, Bridge) -> **Information Layer**.

## High-Level Architecture

![Data Vault High Level Architecture](images/architecture.png)

## Data Flow

```
@CSV_STAGE (6 CSVs)
    │
    ▼  COPY INTO temp tables → INSERT with hash keys
┌──────────────────────────────────┐
│  DV_STAGING                      │   Staging with DV metadata
│  ├─ STG_CRM_CUST_INFO            │   + HK_CUSTOMER, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
│  ├─ STG_CRM_PRD_INFO             │   + HK_PRODUCT, CAT_ID derived, CLEAN_PRD_KEY, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
│  ├─ STG_CRM_SALES_DETAILS        │   + HK_ORDER, HK_CUSTOMER, HK_PRODUCT, HK_LINK_ORDER, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
│  ├─ STG_ERP_CUST_AZ12            │   + CLEAN_CID, HK_CUSTOMER, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
│  ├─ STG_ERP_LOC_A101             │   + CLEAN_CID, HK_CUSTOMER, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
│  └─ STG_ERP_PX_CAT_G1V2          │   + HK_CATEGORY, HASH_DIFF, RECORD_SOURCE, LOAD_TIMESTAMP
└──────────────────────────────────┘
    │
    ▼  Insert-only with hash-diff delta detection
┌──────────────────────────────────┐
│  DV_RAW_VAULT                    │
│                                  │
│  HUBS (business keys)            │
│  ├─ HUB_CUSTOMER                 │   PK: HK_CUSTOMER  BK: CUSTOMER_KEY
│  ├─ HUB_PRODUCT                  │   PK: HK_PRODUCT   BK: PRODUCT_KEY
│  ├─ HUB_ORDER                    │   PK: HK_ORDER     BK: ORDER_NUMBER
│  └─ HUB_CATEGORY                 │   PK: HK_CATEGORY  BK: CATEGORY_ID
│                                  │
│  LINKS (relationships)           │
│  ├─ LNK_ORDER                    │   Order ↔ Customer ↔ Product
│  └─ LNK_PRODUCT_CATEGORY         │   Product ↔ Category
│                                  │
│  SATELLITES (descriptive attrs)  │
│  ├─ SAT_CUSTOMER_CRM             │   Name, marital status, gender, create date
│  ├─ SAT_CUSTOMER_ERP_DEMO        │   Birthdate, gender (from ERP)
│  ├─ SAT_CUSTOMER_ERP_LOC         │   Country (from ERP)
│  ├─ SAT_PRODUCT                  │   Product details, cost, line, dates
│  ├─ SAT_ORDER                    │   Order dates, sales, quantity, price
│  └─ SAT_CATEGORY                 │   Category, subcategory, maintenance
└──────────────────────────────────┘
    │
    ▼  PIT & Bridge tables (pre-joined for query performance)
┌──────────────────────────────────┐
│  DV_BUSINESS_VAULT               │   Performance / query assist layer
│                                  │
│  PIT TABLES (point-in-time)      │
│  ├─ BV_PIT_CUSTOMER              │   Snapshot timestamps → satellite load_ts for CRM, ERP_DEMO, ERP_LOC
│  └─ BV_PIT_PRODUCT               │   Snapshot timestamps → satellite load_ts for PRODUCT, CATEGORY
│                                  │
│  BRIDGE TABLES                   │
│  └─ BV_BRIDGE_ORDER              │   LNK_ORDER pre-joined with HUB business keys resolved
└──────────────────────────────────┘
    │
    ▼  Star schema views for BI/reporting consumption
┌──────────────────────────────────┐
│  DV_INFORMATION_LAYER            │   Star schema (dimensions + facts)
│  ├─ DIM_CUSTOMERS                │   Hub + latest CRM/ERP_DEMO/ERP_LOC satellites
│  ├─ DIM_PRODUCTS                 │   Hub + latest PRODUCT + CATEGORY satellites (active only)
│  ├─ DIM_DATE                     │   Generated date spine (2000-2030)
│  └─ FACT_SALES                   │   BV_BRIDGE_ORDER + latest SAT_ORDER + dimension SKs
└──────────────────────────────────┘
```

## Data Vault Model

![DV model](images/complete_vault.png)

## Information Layer (Star Schema)

![Star Schema](images/information_layer_star_schema.png)


---

## Naming Conventions & Acronyms

### Table Prefixes

| Prefix  | Meaning                  | Example              |
|---------|--------------------------|----------------------|
| `HUB_`  | Hub — core business entity | `HUB_CUSTOMER`      |
| `LNK_`  | Link — relationship between hubs | `LNK_ORDER`   |
| `SAT_`  | Satellite — descriptive/historical attributes | `SAT_PRODUCT` |
| `STG_`  | Staging table            | `STG_CRM_CUST_INFO`  |
| `BV_`   | Business Vault table     | `BV_PIT_CUSTOMER`    |
| `DIM_`  | Dimension view (Information Layer) | `DIM_CUSTOMERS` |
| `FACT_` | Fact view (Information Layer) | `FACT_SALES`      |

### Satellite Name Suffixes

| Suffix   | Meaning                                      | Example                  |
|----------|----------------------------------------------|--------------------------|
| `_CRM`   | Sourced from CRM system                      | `SAT_CUSTOMER_CRM`       |
| `_ERP`   | Sourced from ERP system                      | `SAT_CUSTOMER_ERP_DEMO`  |
| `_DEMO`  | **Demographics** (birthdate, gender)         | `SAT_CUSTOMER_ERP_DEMO`  |
| `_LOC`   | **Location** (country, region)               | `SAT_CUSTOMER_ERP_LOC`   |

### Column Acronyms

| Acronym          | Full Name                        |
|------------------|----------------------------------|
| `HK_`            | Hash Key (MD5 surrogate)         |
| `BK`             | Business Key                     |
| `PK`             | Primary Key                      |
| `FK`             | Foreign Key                      |
| `HASH_DIFF`      | Hash Difference (change detection) |
| `LOAD_TIMESTAMP` | Record load timestamp            |
| `CST_`           | Customer                         |
| `PRD_`           | Product                          |
| `SLS_`           | Sales                            |
| `CAT`            | Category                         |
| `SUBCAT`         | Subcategory                      |
| `GNDR`           | Gender                           |
| `BDATE`          | Birthdate                        |
| `CNTRY`          | Country                          |
| `NM`             | Name                             |
| `DT`             | Date                             |

### Source System Tags

| Tag   | Source System                                |
|-------|----------------------------------------------|
| `CRM` | Customer Relationship Management system      |
| `ERP` | Enterprise Resource Planning system          |

---

## Core Concepts

### Hash Keys

All business keys are hashed using `MD5()` to create surrogate hash keys:

| Hash Key           | Business Key Source                          | Hash Formula |
|--------------------|----------------------------------------------|--------------|
| `HK_CUSTOMER`      | `CST_KEY` (CRM) or `CID` (ERP, cleaned)    | `MD5(UPPER(TRIM(key)))` |
| `HK_PRODUCT`       | `PRD_KEY` (after splitting, chars 7+)        | `MD5(UPPER(TRIM(key)))` |
| `HK_ORDER`         | `SLS_ORD_NUM`                                | `MD5(UPPER(TRIM(key)))` |
| `HK_CATEGORY`      | `ID` (from ERP categories)                   | `MD5(UPPER(TRIM(key)))` |
| `HK_LINK_ORDER`    | Composite: ORD_NUM + PRD_KEY + CUST_ID       | `MD5(CONCAT_WS('\|\|', ...))` |
| `HK_LINK_PROD_CAT` | Composite: HK_PRODUCT + HK_CATEGORY          | `MD5(CONCAT_WS('\|\|', ...))` |

> **Note:** In `STG_CRM_SALES_DETAILS`, `HK_CUSTOMER` is computed as `MD5(UPPER(TRIM('AW000' || SLS_CUST_ID)))` to reconstruct the `CST_KEY` format used by `HUB_CUSTOMER`.

### Hash Diff

Every satellite uses a `HASH_DIFF` column — an MD5 hash of all descriptive attributes. During loads, a new satellite record is only inserted when `HASH_DIFF` differs from the latest existing record for that hub key. This enables **insert-only change detection**.

### Audit Columns

Every table includes:

| Column           | Purpose                              |
|------------------|--------------------------------------|
| `LOAD_TIMESTAMP` | When the record was loaded           |
| `RECORD_SOURCE`  | Source system identifier (`CRM`/`ERP`)|
| `HASH_DIFF`      | Change detection hash (satellites)   |

## Entity Inventory

### Hubs (4 tables)

| Hub             | Business Key    | Source                 |
|-----------------|-----------------|------------------------|
| `HUB_CUSTOMER`  | `CUSTOMER_KEY`  | CRM cust_info, ERP cust_az12, ERP loc_a101 |
| `HUB_PRODUCT`   | `PRODUCT_KEY`   | CRM prd_info           |
| `HUB_ORDER`     | `ORDER_NUMBER`  | CRM sales_details      |
| `HUB_CATEGORY`  | `CATEGORY_ID`   | ERP px_cat_g1v2        |

### Links (2 tables)

| Link                    | Connects                          |
|-------------------------|-----------------------------------|
| `LNK_ORDER`             | HUB_ORDER ↔ HUB_CUSTOMER ↔ HUB_PRODUCT |
| `LNK_PRODUCT_CATEGORY`  | HUB_PRODUCT ↔ HUB_CATEGORY       |

### Satellites (6 tables)

| Satellite               | Parent        | Attributes                                    | Source |
|-------------------------|---------------|-----------------------------------------------|--------|
| `SAT_CUSTOMER_CRM`      | HUB_CUSTOMER | Name, marital status, gender, create date     | CRM    |
| `SAT_CUSTOMER_ERP_DEMO` | HUB_CUSTOMER | Birthdate, gender                             | ERP    |
| `SAT_CUSTOMER_ERP_LOC`  | HUB_CUSTOMER | Country                                       | ERP    |
| `SAT_PRODUCT`           | HUB_PRODUCT  | Name, cost, line, start/end dates             | CRM    |
| `SAT_ORDER`             | LNK_ORDER    | Order/ship/due dates, sales, quantity, price  | CRM    |
| `SAT_CATEGORY`          | HUB_CATEGORY | Category, subcategory, maintenance            | ERP    |

## Business Vault Tables

Performance-assist tables that pre-join and snapshot raw vault data for efficient downstream querying:

### PIT Tables (Point-in-Time)

One row per (hub key, snapshot timestamp). For each snapshot, stores the MAX satellite `LOAD_TIMESTAMP` that was current at that point. Enables efficient equi-joins instead of correlated subqueries when retrieving historical satellite records.

| Table               | Parent Hub    | Connected Satellites                                    |
|---------------------|---------------|---------------------------------------------------------|
| `BV_PIT_CUSTOMER`   | HUB_CUSTOMER  | SAT_CUSTOMER_CRM, SAT_CUSTOMER_ERP_DEMO, SAT_CUSTOMER_ERP_LOC |
| `BV_PIT_PRODUCT`    | HUB_PRODUCT   | SAT_PRODUCT, SAT_CATEGORY (via LNK_PRODUCT_CATEGORY)    |

### Bridge Tables

Pre-resolve link hash keys to hub business keys, eliminating multi-hop joins at query time.

| Table               | Source Link  | Resolved Business Keys                    |
|---------------------|--------------|-------------------------------------------|
| `BV_BRIDGE_ORDER`   | LNK_ORDER    | ORDER_NUMBER, CUSTOMER_NUMBER, PRODUCT_NUMBER |

## Information Layer (Star Schema Views)

The final consumption layer providing a classic star schema for BI and reporting. Dimension views query the Raw Vault directly; the fact view leverages the Business Vault bridge table.

| View              | Type      | Description                                                             |
|-------------------|-----------|-------------------------------------------------------------------------|
| `DIM_CUSTOMERS`   | Dimension | HUB_CUSTOMER + latest SAT_CUSTOMER_CRM, SAT_CUSTOMER_ERP_DEMO, SAT_CUSTOMER_ERP_LOC. Business rules: gender precedence (CRM over ERP), age calculation. |
| `DIM_PRODUCTS`    | Dimension | HUB_PRODUCT + latest SAT_PRODUCT + SAT_CATEGORY (via LNK_PRODUCT_CATEGORY). Active products only (PRD_END_DT IS NULL). |
| `DIM_DATE`        | Dimension | Generated date spine (2000-01-01 to 2030-12-31). No raw vault dependency. |
| `FACT_SALES`      | Fact      | BV_BRIDGE_ORDER + latest SAT_ORDER + DIM_CUSTOMERS.CUSTOMER_SK + DIM_PRODUCTS.PRODUCT_SK. Derives ORDER_DATE, SHIPPING_DATE, FULFILLMENT_DAYS, UNIT_PRICE, IS_HIGH_VALUE. |

---

## Quality Checks

| Check Type                  | What It Validates                                    |
|-----------------------------|------------------------------------------------------|
| Hub duplicate hash keys     | No two rows share the same HK in a hub               |
| Link referential integrity  | All FK hash keys in links exist in their parent hubs  |
| Satellite PK uniqueness     | No duplicate (HK, LOAD_TIMESTAMP) pairs               |
| BV PIT/Bridge consistency   | No duplicate keys in PIT or Bridge tables              |
| Info Layer SK uniqueness    | No duplicate CUSTOMER_SK or PRODUCT_SK in dimension views |

**Expected result for all checks:** Zero rows returned.

## Execution Order

```
1. ddl_raw_vault.sql            →  Create hubs, links, satellites
2. ddl_staging.sql              →  Create staging tables
3. proc_load_staging.sql        →  Create staging load procedure
4. CALL LOAD_DV_STAGING()       →  Load CSVs → staging with hash keys
5. proc_load_raw_vault.sql      →  Create raw vault load procedure
6. CALL LOAD_RAW_VAULT()        →  Load staging → raw vault (insert-only)
7. ddl_business_vault.sql       →  Create PIT and Bridge tables
8. initial_load_business_vault  →  Backfill PIT/Bridge from raw vault history
9. proc_load_business_vault.sql →  Create incremental BV load procedure
10. ddl_information_layer.sql   →  Create dimension views (DIM_CUSTOMERS, DIM_PRODUCTS, DIM_DATE)
11. ddl_fact_views.sql          →  Create fact view (FACT_SALES, depends on dims + bridge)
12. quality_checks_data_vault   →  Validate all layers
```

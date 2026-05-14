# Naming Conventions

Standards for all database objects in the DATA_WAREHOUSE project, covering both Medallion and Data Vault 2.0 architectures.

---

## General Principles

- **Case:** UPPER_CASE for all Snowflake object names (database, schema, table, column, view, procedure).
- **Word Separator:** Underscores (`_`) between words (snake_case convention).
- **Language:** English for all names.
- **Reserved Words:** Do not use SQL reserved words as object names.
- **Fully Qualified Names:** Always use `DATABASE.SCHEMA.OBJECT` in procedures and cross-schema references.

---

## Schema Naming

| Schema              | Architecture | Convention                      |
|---------------------|--------------|----------------------------------|
| `STAGING`           | Shared       | Shared staging resources         |
| `MEDALLION_BRONZE`  | Medallion    | `MEDALLION_` + layer name        |
| `MEDALLION_SILVER`  | Medallion    | `MEDALLION_` + layer name        |
| `MEDALLION_GOLD`    | Medallion    | `MEDALLION_` + layer name        |
| `DV_STAGING`        | Data Vault   | `DV_` + vault layer name         |
| `DV_RAW_VAULT`      | Data Vault   | `DV_` + vault layer name         |
| `DV_BUSINESS_VAULT` | Data Vault   | `DV_` + vault layer name         |
| `DV_INFORMATION_LAYER` | Data Vault | `DV_` + vault layer name        |

---

## Medallion Table Naming

### Bronze & Silver Rules

Pattern: **`<SOURCE_SYSTEM>_<ENTITY>`**

- `<SOURCE_SYSTEM>`: Name of the source system (`CRM`, `ERP`).
- `<ENTITY>`: Exact table name from the source system, preserved without renaming.

| Example             | Meaning                                |
|---------------------|----------------------------------------|
| `CRM_CUST_INFO`    | Customer info from CRM system          |
| `ERP_LOC_A101`     | Location data from ERP system          |
| `CRM_SALES_DETAILS`| Sales transactions from CRM            |

### Gold Rules

Pattern: **`<CATEGORY>_<ENTITY>`**

- `<CATEGORY>`: Role of the table (`DIM`, `FACT`, `AGG`).
- `<ENTITY>`: Business-aligned descriptive name.

| Pattern  | Meaning            | Examples                              |
|----------|--------------------|---------------------------------------|
| `DIM_`   | Dimension table    | `DIM_CUSTOMERS`, `DIM_PRODUCTS`       |
| `FACT_`  | Fact table         | `FACT_SALES`                          |
| `AGG_`   | Aggregated table   | `AGG_SALES_MONTHLY`                   |

---

## Data Vault Table Naming

### Hubs

Pattern: **`HUB_<ENTITY>`**

| Example         | Business Key     |
|-----------------|------------------|
| `HUB_CUSTOMER`  | `CUSTOMER_KEY`   |
| `HUB_PRODUCT`   | `PRODUCT_KEY`    |
| `HUB_ORDER`     | `ORDER_NUMBER`   |
| `HUB_CATEGORY`  | `CATEGORY_ID`    |

### Links

Pattern: **`LNK_<RELATIONSHIP>`**

| Example                | Connects                                |
|------------------------|-----------------------------------------|
| `LNK_ORDER`           | HUB_ORDER ↔ HUB_CUSTOMER ↔ HUB_PRODUCT |
| `LNK_PRODUCT_CATEGORY`| HUB_PRODUCT ↔ HUB_CATEGORY             |

### Satellites

Pattern: **`SAT_<PARENT>_<QUALIFIER>`**

- `<PARENT>`: The hub or link this satellite describes.
- `<QUALIFIER>`: Source system or attribute group (when multiple satellites exist per parent).

| Example                 | Parent        | Source/Qualifier  |
|-------------------------|---------------|-------------------|
| `SAT_CUSTOMER_CRM`      | HUB_CUSTOMER | CRM attributes    |
| `SAT_CUSTOMER_ERP_DEMO` | HUB_CUSTOMER | ERP demographics  |
| `SAT_CUSTOMER_ERP_LOC`  | HUB_CUSTOMER | ERP location      |
| `SAT_PRODUCT`           | HUB_PRODUCT  | (single source)   |
| `SAT_ORDER`             | LNK_ORDER    | Order details     |
| `SAT_CATEGORY`          | HUB_CATEGORY | Category details  |

### Staging

Pattern: **`STG_<SOURCE_SYSTEM>_<ENTITY>`**

| Example                  | Source     |
|--------------------------|-----------|
| `STG_CRM_CUST_INFO`     | CRM       |
| `STG_ERP_PX_CAT_G1V2`   | ERP       |

### Business Vault

Pattern: **`BV_<TYPE>_<ENTITY>`**

| Example             | Type                |
|---------------------|---------------------|
| `BV_PIT_CUSTOMER`   | Point-in-Time table |
| `BV_PIT_PRODUCT`    | Point-in-Time table |
| `BV_BRIDGE_ORDER`   | Bridge table        |

### Information Layer

Pattern: **`<CATEGORY>_<ENTITY>`** (same as Gold layer)

| Example           | Type      |
|-------------------|-----------| 
| `DIM_CUSTOMERS`   | Dimension |
| `DIM_PRODUCTS`    | Dimension |
| `DIM_DATE`        | Dimension |
| `FACT_SALES`      | Fact      |

---

## Column Naming

### Surrogate Keys

Pattern: **`<ENTITY>_SK`** (Information Layer / Gold)

| Column          | Table             |
|-----------------|-------------------|
| `CUSTOMER_SK`   | DIM_CUSTOMERS     |
| `PRODUCT_SK`    | DIM_PRODUCTS      |

### Hash Keys (Data Vault)

Pattern: **`HK_<ENTITY>`**

| Column              | Purpose                              |
|---------------------|--------------------------------------|
| `HK_CUSTOMER`       | MD5 hash of customer business key    |
| `HK_PRODUCT`        | MD5 hash of product business key     |
| `HK_ORDER`          | MD5 hash of order business key       |
| `HK_LINK_ORDER`     | MD5 hash of composite link key       |
| `HK_LINK_PROD_CAT`  | MD5 hash of composite link key       |

### Technical / Metadata Columns

| Column            | Convention            | Used In      |
|-------------------|-----------------------|-------------|
| `DWH_CREATE_DATE` | `DWH_` prefix         | Medallion Silver tables |
| `LOAD_TIMESTAMP`  | Standard DV name      | All Data Vault tables   |
| `RECORD_SOURCE`   | Standard DV name      | All Data Vault tables   |
| `HASH_DIFF`       | Standard DV name      | All Satellite tables    |

---

## Stored Procedures

### Medallion

Pattern: **`LOAD_<LAYER>`**

| Procedure       | Schema           |
|-----------------|------------------|
| `LOAD_BRONZE`   | MEDALLION_BRONZE |
| `LOAD_SILVER`   | MEDALLION_SILVER |

### Data Vault

Pattern: **`LOAD_<VAULT_LAYER>`** or **`PROC_LOAD_<VAULT_LAYER>`**

| Procedure                    | Schema           |
|------------------------------|------------------|
| `LOAD_DV_STAGING`            | DV_STAGING       |
| `LOAD_RAW_VAULT`             | DV_RAW_VAULT     |
| `PROC_LOAD_BUSINESS_VAULT`   | DV_BUSINESS_VAULT|

---

## File Naming

| File Pattern                 | Purpose                              |
|------------------------------|--------------------------------------|
| `init_database.sql`         | Database and schema creation         |
| `ddl_<layer>.sql`           | Table/view definitions for a layer   |
| `proc_load_<layer>.sql`     | Stored procedure for loading a layer |
| `quality_checks_<layer>.sql`| Validation queries for a layer       |
| `README.md`                 | Documentation for a subfolder        |

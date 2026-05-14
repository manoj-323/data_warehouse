# Data Catalog

Complete column-level documentation for the business-ready layers of both architectures.

---

## Medallion Architecture — Gold Layer

### 1. MEDALLION_GOLD.DIM_CUSTOMERS

Customer dimension enriched with demographics and geography from CRM and ERP sources.

| Column           | Data Type    | Description                                                                 |
|------------------|--------------|-----------------------------------------------------------------------------|
| CUSTOMER_KEY     | INT          | Surrogate key (ROW_NUMBER), uniquely identifies each customer record        |
| CUSTOMER_ID      | INT          | Natural key from CRM source (CST_ID)                                       |
| CUSTOMER_NUMBER  | VARCHAR(50)  | Alphanumeric business identifier for the customer (CST_KEY)                 |
| FIRST_NAME       | VARCHAR(50)  | Customer's first name (trimmed)                                            |
| LAST_NAME        | VARCHAR(50)  | Customer's last name (trimmed)                                             |
| COUNTRY          | VARCHAR(50)  | Country of residence (expanded from code: DE→Germany, US/USA→United States)|
| MARITAL_STATUS   | VARCHAR(50)  | Standardized: `Single`, `Married`, or `n/a`                                |
| GENDER           | VARCHAR(50)  | CRM primary, ERP fallback. Values: `Male`, `Female`, `n/a`                 |
| BIRTHDATE        | DATE         | Date of birth from ERP (future dates nullified)                            |
| CREATE_DATE      | DATE         | Date the customer record was created in CRM                                |

**Source Tables:** `MEDALLION_SILVER.CRM_CUST_INFO` + `MEDALLION_SILVER.ERP_CUST_AZ12` + `MEDALLION_SILVER.ERP_LOC_A101`
**Join Keys:** `CST_KEY = CID`

---

### 2. MEDALLION_GOLD.DIM_PRODUCTS

Product dimension with category hierarchy. Only current products (no historical versions).

| Column              | Data Type    | Description                                                              |
|---------------------|--------------|--------------------------------------------------------------------------|
| PRODUCT_KEY         | INT          | Surrogate key (ROW_NUMBER), uniquely identifies each product record      |
| PRODUCT_ID          | INT          | Natural key from CRM source (PRD_ID)                                     |
| PRODUCT_NUMBER      | VARCHAR(50)  | Business product identifier (extracted from PRD_KEY, chars 7+)           |
| PRODUCT_NAME        | VARCHAR(50)  | Descriptive product name including type, color, size                      |
| CATEGORY_ID         | VARCHAR(50)  | Category identifier (derived from first 5 chars of original PRD_KEY)     |
| CATEGORY            | VARCHAR(50)  | Top-level classification (e.g., `Bikes`, `Components`)                   |
| SUBCATEGORY         | VARCHAR(50)  | Detailed classification within category                                   |
| MAINTENANCE         | VARCHAR(50)  | Whether product requires maintenance: `Yes`, `No`                        |
| COST                | INT          | Base cost in monetary units (NULLs replaced with 0)                      |
| PRODUCT_LINE        | VARCHAR(50)  | Expanded product line: `Mountain`, `Road`, `Touring`, `Other Sales`, `n/a`|
| START_DATE          | DATE         | Date product became available for sale                                   |

**Source Tables:** `MEDALLION_SILVER.CRM_PRD_INFO` + `MEDALLION_SILVER.ERP_PX_CAT_G1V2`
**Join Key:** `CAT_ID = ID`
**Filter:** `PRD_END_DT IS NULL` (current records only)

---

### 3. MEDALLION_GOLD.FACT_SALES

Sales transaction fact table linked to customer and product dimensions via surrogate keys.

| Column          | Data Type    | Description                                                          |
|-----------------|--------------|----------------------------------------------------------------------|
| ORDER_NUMBER    | VARCHAR(50)  | Unique alphanumeric sales order identifier (e.g., `SO54496`)         |
| PRODUCT_KEY     | INT          | Foreign key → DIM_PRODUCTS.PRODUCT_KEY                               |
| CUSTOMER_KEY    | INT          | Foreign key → DIM_CUSTOMERS.CUSTOMER_KEY                             |
| ORDER_DATE      | DATE         | Date the order was placed (converted from YYYYMMDD int)              |
| SHIPPING_DATE   | DATE         | Date the order was shipped                                           |
| DUE_DATE        | DATE         | Payment due date                                                     |
| SALES_AMOUNT    | INT          | Total monetary value of the line item (recalculated if inconsistent) |
| QUANTITY        | INT          | Number of units ordered                                              |
| PRICE           | INT          | Price per unit (corrected if negative/null)                          |

**Source Tables:** `MEDALLION_SILVER.CRM_SALES_DETAILS` + `MEDALLION_GOLD.DIM_PRODUCTS` + `MEDALLION_GOLD.DIM_CUSTOMERS`
**Join Keys:** `SLS_PRD_KEY = PRODUCT_NUMBER`, `SLS_CUST_ID = CUSTOMER_ID`

---

## Data Vault 2.0 — Business Vault

### 4. DV_BUSINESS_VAULT.BV_PIT_CUSTOMER

Point-in-Time table for the customer hub. One row per (customer, snapshot timestamp), recording which satellite version was current at each snapshot.

| Column               | Data Type      | Description                                                        |
|----------------------|----------------|--------------------------------------------------------------------|
| HK_CUSTOMER          | VARCHAR(32)    | Hash key — FK to HUB_CUSTOMER                                     |
| CUSTOMER_KEY         | VARCHAR(50)    | Business key from HUB_CUSTOMER                                    |
| SNAPSHOT_TIMESTAMP   | TIMESTAMP_NTZ  | Point in time when a satellite change occurred                     |
| SAT_CRM_LOAD_TS      | TIMESTAMP_NTZ  | LOAD_TIMESTAMP of the SAT_CUSTOMER_CRM record current at snapshot  |
| SAT_ERP_DEMO_LOAD_TS | TIMESTAMP_NTZ  | LOAD_TIMESTAMP of the SAT_CUSTOMER_ERP_DEMO record current at snapshot |
| SAT_ERP_LOC_LOAD_TS  | TIMESTAMP_NTZ  | LOAD_TIMESTAMP of the SAT_CUSTOMER_ERP_LOC record current at snapshot  |

**PK:** (HK_CUSTOMER, SNAPSHOT_TIMESTAMP)
**Source:** SAT_CUSTOMER_CRM + SAT_CUSTOMER_ERP_DEMO + SAT_CUSTOMER_ERP_LOC (snapshot timestamps), HUB_CUSTOMER (business key)

---

### 5. DV_BUSINESS_VAULT.BV_PIT_PRODUCT

Point-in-Time table for the product hub. One row per (product, snapshot timestamp).

| Column               | Data Type      | Description                                                        |
|----------------------|----------------|--------------------------------------------------------------------|
| HK_PRODUCT           | VARCHAR(32)    | Hash key — FK to HUB_PRODUCT                                      |
| PRODUCT_KEY          | VARCHAR(50)    | Business key from HUB_PRODUCT                                     |
| SNAPSHOT_TIMESTAMP   | TIMESTAMP_NTZ  | Point in time when a satellite change occurred                     |
| SAT_PRODUCT_LOAD_TS  | TIMESTAMP_NTZ  | LOAD_TIMESTAMP of the SAT_PRODUCT record current at snapshot       |
| SAT_CATEGORY_LOAD_TS | TIMESTAMP_NTZ  | LOAD_TIMESTAMP of the SAT_CATEGORY record current at snapshot      |

**PK:** (HK_PRODUCT, SNAPSHOT_TIMESTAMP)
**Source:** SAT_PRODUCT + SAT_CATEGORY (via LNK_PRODUCT_CATEGORY) snapshot timestamps, HUB_PRODUCT (business key)

---

### 6. DV_BUSINESS_VAULT.BV_BRIDGE_ORDER

Bridge table that pre-joins LNK_ORDER with its 3 parent hubs, resolving hash keys to business keys.

| Column           | Data Type      | Description                                              |
|------------------|----------------|----------------------------------------------------------|
| HK_LINK_ORDER    | VARCHAR(32)    | Hash key — FK to LNK_ORDER                               |
| HK_ORDER         | VARCHAR(32)    | Hash key — FK to HUB_ORDER                               |
| HK_CUSTOMER      | VARCHAR(32)    | Hash key — FK to HUB_CUSTOMER                            |
| HK_PRODUCT       | VARCHAR(32)    | Hash key — FK to HUB_PRODUCT                             |
| ORDER_NUMBER     | VARCHAR(50)    | Business key resolved from HUB_ORDER                     |
| CUSTOMER_NUMBER  | VARCHAR(50)    | Business key resolved from HUB_CUSTOMER                  |
| PRODUCT_NUMBER   | VARCHAR(50)    | Business key resolved from HUB_PRODUCT                   |
| LOAD_TIMESTAMP   | TIMESTAMP_NTZ  | When the link record was loaded                          |
| RECORD_SOURCE    | VARCHAR(50)    | Source system identifier                                 |

**PK:** HK_LINK_ORDER
**Source:** LNK_ORDER + HUB_ORDER + HUB_CUSTOMER + HUB_PRODUCT

---

## Data Vault 2.0 — Information Layer

### 7. DV_INFORMATION_LAYER.DIM_CUSTOMERS

Customer dimension assembled from hub and latest satellite records across CRM and ERP sources.

| Column           | Data Type    | Description                                                                 |
|------------------|--------------|-----------------------------------------------------------------------------|
| CUSTOMER_SK      | INT          | Surrogate key (ROW_NUMBER), uniquely identifies each customer record        |
| CUSTOMER_ID      | INT          | Natural key from SAT_CUSTOMER_CRM (CST_ID)                                 |
| CUSTOMER_NUMBER  | VARCHAR(50)  | Business key from HUB_CUSTOMER (CUSTOMER_KEY)                              |
| FIRST_NAME       | VARCHAR(50)  | From latest SAT_CUSTOMER_CRM                                               |
| LAST_NAME        | VARCHAR(50)  | From latest SAT_CUSTOMER_CRM                                               |
| COUNTRY          | VARCHAR(50)  | From latest SAT_CUSTOMER_ERP_LOC                                           |
| MARITAL_STATUS   | VARCHAR(50)  | From latest SAT_CUSTOMER_CRM                                               |
| GENDER           | VARCHAR(50)  | CRM primary (SAT_CUSTOMER_CRM), ERP fallback (SAT_CUSTOMER_ERP_DEMO)       |
| BIRTHDATE        | DATE         | From latest SAT_CUSTOMER_ERP_DEMO                                          |
| AGE              | INT          | Computed: DATEDIFF('YEAR', BDATE, CURRENT_DATE)                            |
| CREATE_DATE      | DATE         | From latest SAT_CUSTOMER_CRM                                               |

**Source:** HUB_CUSTOMER + SAT_CUSTOMER_CRM (latest) + SAT_CUSTOMER_ERP_DEMO (latest) + SAT_CUSTOMER_ERP_LOC (latest)

---

### 8. DV_INFORMATION_LAYER.DIM_PRODUCTS

Product dimension assembled from product hub, product satellite, product-category link, and category satellite.

| Column              | Data Type    | Description                                                              |
|---------------------|--------------|--------------------------------------------------------------------------|
| PRODUCT_SK          | INT          | Surrogate key (ROW_NUMBER)                                               |
| PRODUCT_ID          | INT          | Natural key from SAT_PRODUCT (PRD_ID)                                    |
| PRODUCT_NUMBER      | VARCHAR(50)  | Business key from HUB_PRODUCT (PRODUCT_KEY)                              |
| PRODUCT_NAME        | VARCHAR(50)  | From latest SAT_PRODUCT                                                  |
| CATEGORY_ID         | VARCHAR(50)  | From HUB_CATEGORY via LNK_PRODUCT_CATEGORY                              |
| CATEGORY            | VARCHAR(50)  | From latest SAT_CATEGORY                                                 |
| SUBCATEGORY         | VARCHAR(50)  | From latest SAT_CATEGORY                                                 |
| MAINTENANCE         | VARCHAR(50)  | From latest SAT_CATEGORY                                                 |
| COST                | INT          | From latest SAT_PRODUCT                                                  |
| PRODUCT_LINE        | VARCHAR(50)  | From latest SAT_PRODUCT                                                  |
| START_DATE          | DATE         | From latest SAT_PRODUCT (converted from VARCHAR)                         |

**Source:** HUB_PRODUCT + SAT_PRODUCT (latest) + LNK_PRODUCT_CATEGORY + HUB_CATEGORY + SAT_CATEGORY (latest)
**Filter:** `PRD_END_DT IS NULL` (current records only)

---

### 9. DV_INFORMATION_LAYER.DIM_DATE

Generated date dimension covering 2000-01-01 to 2030-12-31. No raw vault dependency.

| Column         | Data Type | Description                              |
|----------------|-----------|------------------------------------------|
| DATE_KEY       | DATE      | Primary key — the calendar date          |
| FULL_DATE      | DATE      | Same as DATE_KEY                         |
| YEAR           | INT       | Calendar year                            |
| QUARTER        | INT       | Calendar quarter (1-4)                   |
| MONTH          | INT       | Calendar month (1-12)                    |
| MONTH_NAME     | VARCHAR   | Abbreviated month name (Jan, Feb, etc.)  |
| WEEK_OF_YEAR   | INT       | ISO week number                          |
| DAY_OF_WEEK    | INT       | Day of week (0=Sun, 6=Sat)              |
| DAY_NAME       | VARCHAR   | Abbreviated day name (Mon, Tue, etc.)    |
| DAY_OF_YEAR    | INT       | Day number within year (1-366)           |
| IS_WEEKEND     | BOOLEAN   | TRUE if Saturday or Sunday               |

**Source:** Generated via GENERATOR(ROWCOUNT => 11323)

---

### 10. DV_INFORMATION_LAYER.FACT_SALES

Sales fact view using the bridge table for order resolution and latest SAT_ORDER for descriptive attributes.

| Column          | Data Type    | Description                                                          |
|-----------------|--------------|----------------------------------------------------------------------|
| ORDER_NUMBER    | VARCHAR(50)  | From BV_BRIDGE_ORDER                                                 |
| CUSTOMER_KEY    | INT          | Foreign key → DIM_CUSTOMERS.CUSTOMER_SK                              |
| PRODUCT_KEY     | INT          | Foreign key → DIM_PRODUCTS.PRODUCT_SK                                |
| ORDER_DATE      | DATE         | Converted from YYYYMMDD integer (latest SAT_ORDER)                   |
| SHIPPING_DATE   | DATE         | Converted from YYYYMMDD integer (latest SAT_ORDER)                   |
| DUE_DATE        | DATE         | Converted from YYYYMMDD integer (latest SAT_ORDER)                   |
| SALES_AMOUNT    | INT          | Total monetary value of the line item                                |
| QUANTITY        | INT          | Number of units ordered                                              |
| PRICE           | INT          | Price per unit                                                       |
| UNIT_PRICE      | DECIMAL      | Derived: PRICE / QUANTITY (rounded to 2 decimals)                    |
| FULFILLMENT_DAYS| INT          | Derived: DATEDIFF(ORDER_DATE, SHIPPING_DATE)                         |
| IS_HIGH_VALUE   | BOOLEAN      | Derived: TRUE if SALES_AMOUNT > 1000                                 |

**Source:** BV_BRIDGE_ORDER + SAT_ORDER (latest) + DIM_CUSTOMERS (SK) + DIM_PRODUCTS (SK)

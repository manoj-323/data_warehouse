/*
===============================================================================
DDL Script: Information Layer - Dimension Views
===============================================================================
Script Purpose:
    Creates the DV_INFORMATION_LAYER schema and dimension views that form
    the star schema for BI/reporting consumption.

    These views query the Raw Vault directly (no BV dependency) and apply
    business rules (gender precedence, age calculation, date cleaning).

    Views:
      - DIM_CUSTOMERS : Customer dimension (hub + 3 satellites, latest record)
      - DIM_PRODUCTS  : Product dimension  (hub + product/category satellites)
      - DIM_DATE      : Generated date dimension (2000-2030)

    Dependencies:
      Raw Vault tables only. No Business Vault dependency.
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;

CREATE SCHEMA IF NOT EXISTS DV_INFORMATION_LAYER;
USE SCHEMA DV_INFORMATION_LAYER;

-- ================================================================
-- DIM_CUSTOMERS
-- ================================================================
-- Queries Raw Vault directly: HUB_CUSTOMER + latest record from
-- each of the 3 customer satellites. Business rules:
--   - Gender precedence: CRM value wins over ERP (unless 'n/a')
--   - Age computed from ERP birthdate
-- ================================================================
CREATE OR REPLACE VIEW DIM_CUSTOMERS AS
WITH LATEST_CRM AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_CUSTOMER ORDER BY LOAD_TIMESTAMP DESC) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_CRM
    ) WHERE RN = 1
),
LATEST_ERP_DEMO AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_CUSTOMER ORDER BY LOAD_TIMESTAMP DESC) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_DEMO
    ) WHERE RN = 1
),
LATEST_ERP_LOC AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_CUSTOMER ORDER BY LOAD_TIMESTAMP DESC) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_LOC
    ) WHERE RN = 1
)
SELECT
    ROW_NUMBER() OVER (ORDER BY H.CUSTOMER_KEY)  AS CUSTOMER_SK,
    SC.CST_ID                                     AS CUSTOMER_ID,
    H.CUSTOMER_KEY                                AS CUSTOMER_NUMBER,
    SC.CST_FIRSTNAME                              AS FIRST_NAME,
    SC.CST_LASTNAME                               AS LAST_NAME,
    SL.CNTRY                                      AS COUNTRY,
    SC.CST_MARITAL_STATUS                         AS MARITAL_STATUS,
    CASE
        WHEN SC.CST_GNDR != 'n/a' THEN SC.CST_GNDR
        ELSE COALESCE(SD.GEN, 'n/a')
    END                                           AS GENDER,
    SD.BDATE                                      AS BIRTHDATE,
    CASE
        WHEN SD.BDATE IS NOT NULL
        THEN DATEDIFF('YEAR', SD.BDATE, CURRENT_DATE())
        ELSE NULL
    END                                           AS AGE,
    SC.CST_CREATE_DATE                            AS CREATE_DATE
FROM DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CUSTOMER H
LEFT JOIN LATEST_CRM SC
    ON H.HK_CUSTOMER = SC.HK_CUSTOMER
LEFT JOIN LATEST_ERP_DEMO SD
    ON H.HK_CUSTOMER = SD.HK_CUSTOMER
LEFT JOIN LATEST_ERP_LOC SL
    ON H.HK_CUSTOMER = SL.HK_CUSTOMER
WHERE SC.HK_CUSTOMER IS NOT NULL;

-- ================================================================
-- DIM_PRODUCTS
-- ================================================================
-- Queries Raw Vault directly: HUB_PRODUCT + latest SAT_PRODUCT,
-- linked to HUB_CATEGORY + latest SAT_CATEGORY via LNK_PRODUCT_CATEGORY.
-- Filters to active products only (PRD_END_DT IS NULL).
-- ================================================================
CREATE OR REPLACE VIEW DIM_PRODUCTS AS
WITH LATEST_PRODUCT AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_PRODUCT ORDER BY LOAD_TIMESTAMP DESC, PRD_END_DT ASC NULLS FIRST) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_PRODUCT
    ) WHERE RN = 1
),
LATEST_CATEGORY AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_CATEGORY ORDER BY LOAD_TIMESTAMP DESC) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CATEGORY
    ) WHERE RN = 1
)
SELECT
    ROW_NUMBER() OVER (ORDER BY SP.PRD_START_DT, H.PRODUCT_KEY)  AS PRODUCT_SK,
    SP.PRD_ID                    AS PRODUCT_ID,
    H.PRODUCT_KEY                AS PRODUCT_NUMBER,
    SP.PRD_NM                    AS PRODUCT_NAME,
    HC.CATEGORY_ID               AS CATEGORY_ID,
    SC.CAT                       AS CATEGORY,
    SC.SUBCAT                    AS SUBCATEGORY,
    SC.MAINTENANCE               AS MAINTENANCE,
    SP.PRD_COST                  AS COST,
    SP.PRD_LINE                  AS PRODUCT_LINE,
    TRY_TO_DATE(SP.PRD_START_DT) AS START_DATE
FROM DATA_WAREHOUSE.DV_RAW_VAULT.HUB_PRODUCT H
INNER JOIN LATEST_PRODUCT SP
    ON H.HK_PRODUCT = SP.HK_PRODUCT
LEFT JOIN DATA_WAREHOUSE.DV_RAW_VAULT.LNK_PRODUCT_CATEGORY LPC
    ON H.HK_PRODUCT = LPC.HK_PRODUCT
LEFT JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CATEGORY HC
    ON LPC.HK_CATEGORY = HC.HK_CATEGORY
LEFT JOIN LATEST_CATEGORY SC
    ON HC.HK_CATEGORY = SC.HK_CATEGORY
WHERE SP.PRD_END_DT IS NULL;

-- ================================================================
-- DIM_DATE
-- ================================================================
-- Generated date spine covering 2000-01-01 to 2030-12-31.
-- No dependency on raw vault — purely computed.
-- ================================================================
CREATE OR REPLACE VIEW DIM_DATE AS
SELECT
    D.DATE_VALUE                                          AS DATE_KEY,
    YEAR(D.DATE_VALUE)                                    AS YEAR,
    QUARTER(D.DATE_VALUE)                                 AS QUARTER,
    MONTH(D.DATE_VALUE)                                   AS MONTH,
    MONTHNAME(D.DATE_VALUE)                               AS MONTH_NAME,
    WEEKOFYEAR(D.DATE_VALUE)                              AS WEEK_OF_YEAR,
    DAYOFWEEK(D.DATE_VALUE)                               AS DAY_OF_WEEK,
    DAYNAME(D.DATE_VALUE)                                 AS DAY_NAME,
    DAYOFYEAR(D.DATE_VALUE)                               AS DAY_OF_YEAR,
    CASE WHEN DAYOFWEEK(D.DATE_VALUE) IN (0, 6) THEN TRUE ELSE FALSE END AS IS_WEEKEND
FROM (
    SELECT DATEADD(DAY, SEQ4(), '2000-01-01'::DATE) AS DATE_VALUE
    FROM TABLE(GENERATOR(ROWCOUNT => 11323))
) D;

/*
===============================================================================
Quality Checks: Silver Layer (Medallion Architecture)
===============================================================================
Script Purpose:
    Validates data consistency, accuracy, and standardization in the
    MEDALLION_SILVER layer. Run after CALL LOAD_SILVER().
    Expectation: All checks should return no results.
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;

-- ====================================================================
-- Checking MEDALLION_SILVER.CRM_CUST_INFO
-- ====================================================================
-- NULLs or Duplicates in Primary Key
SELECT CST_ID, COUNT(*)
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_CUST_INFO
GROUP BY CST_ID
HAVING COUNT(*) > 1 OR CST_ID IS NULL;

-- Unwanted Spaces
SELECT CST_KEY
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_CUST_INFO
WHERE CST_KEY != TRIM(CST_KEY);

-- Marital Status Standardization
SELECT DISTINCT CST_MARITAL_STATUS
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_CUST_INFO;

-- ====================================================================
-- Checking MEDALLION_SILVER.CRM_PRD_INFO
-- ====================================================================
-- NULLs or Duplicates in Primary Key
SELECT PRD_ID, COUNT(*)
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO
GROUP BY PRD_ID
HAVING COUNT(*) > 1 OR PRD_ID IS NULL;

-- Unwanted Spaces
SELECT PRD_NM
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO
WHERE PRD_NM != TRIM(PRD_NM);

-- Negative or NULL Cost
SELECT PRD_COST
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO
WHERE PRD_COST < 0 OR PRD_COST IS NULL;

-- Product Line Standardization
SELECT DISTINCT PRD_LINE
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO;

-- Invalid Date Orders (Start > End)
SELECT *
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO
WHERE PRD_END_DT < PRD_START_DT;

-- ====================================================================
-- Checking MEDALLION_SILVER.CRM_SALES_DETAILS
-- ====================================================================
-- Invalid Date Orders
SELECT *
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_SALES_DETAILS
WHERE SLS_ORDER_DT > SLS_SHIP_DT
   OR SLS_ORDER_DT > SLS_DUE_DT;

-- Sales = Quantity * Price Consistency
SELECT DISTINCT SLS_SALES, SLS_QUANTITY, SLS_PRICE
FROM DATA_WAREHOUSE.MEDALLION_SILVER.CRM_SALES_DETAILS
WHERE SLS_SALES != SLS_QUANTITY * SLS_PRICE
   OR SLS_SALES IS NULL
   OR SLS_QUANTITY IS NULL
   OR SLS_PRICE IS NULL
   OR SLS_SALES <= 0
   OR SLS_QUANTITY <= 0
   OR SLS_PRICE <= 0
ORDER BY SLS_SALES, SLS_QUANTITY, SLS_PRICE;

-- ====================================================================
-- Checking MEDALLION_SILVER.ERP_CUST_AZ12
-- ====================================================================
-- Out-of-Range Birthdates
SELECT DISTINCT BDATE
FROM DATA_WAREHOUSE.MEDALLION_SILVER.ERP_CUST_AZ12
WHERE BDATE < '1924-01-01' OR BDATE > CURRENT_DATE();

-- Gender Standardization
SELECT DISTINCT GEN
FROM DATA_WAREHOUSE.MEDALLION_SILVER.ERP_CUST_AZ12;

-- ====================================================================
-- Checking MEDALLION_SILVER.ERP_LOC_A101
-- ====================================================================
-- Country Standardization
SELECT DISTINCT CNTRY
FROM DATA_WAREHOUSE.MEDALLION_SILVER.ERP_LOC_A101
ORDER BY CNTRY;

-- ====================================================================
-- Checking MEDALLION_SILVER.ERP_PX_CAT_G1V2
-- ====================================================================
-- Unwanted Spaces
SELECT *
FROM DATA_WAREHOUSE.MEDALLION_SILVER.ERP_PX_CAT_G1V2
WHERE CAT != TRIM(CAT)
   OR SUBCAT != TRIM(SUBCAT)
   OR MAINTENANCE != TRIM(MAINTENANCE);

-- Maintenance Standardization
SELECT DISTINCT MAINTENANCE
FROM DATA_WAREHOUSE.MEDALLION_SILVER.ERP_PX_CAT_G1V2;

/*
===============================================================================
Quality Checks: Gold Layer (Medallion Architecture)
===============================================================================
Script Purpose:
    Validates surrogate key uniqueness and referential integrity
    in the MEDALLION_GOLD star schema.
    Expectation: All checks should return no results.
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;

-- ====================================================================
-- Checking DIM_CUSTOMERS: Unique Surrogate Keys
-- ====================================================================
SELECT CUSTOMER_KEY, COUNT(*) AS DUPLICATE_COUNT
FROM DATA_WAREHOUSE.MEDALLION_GOLD.DIM_CUSTOMERS
GROUP BY CUSTOMER_KEY
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking DIM_PRODUCTS: Unique Surrogate Keys
-- ====================================================================
SELECT PRODUCT_KEY, COUNT(*) AS DUPLICATE_COUNT
FROM DATA_WAREHOUSE.MEDALLION_GOLD.DIM_PRODUCTS
GROUP BY PRODUCT_KEY
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking FACT_SALES: Referential Integrity
-- ====================================================================
SELECT F.*
FROM DATA_WAREHOUSE.MEDALLION_GOLD.FACT_SALES F
LEFT JOIN DATA_WAREHOUSE.MEDALLION_GOLD.DIM_CUSTOMERS C
    ON C.CUSTOMER_KEY = F.CUSTOMER_KEY
LEFT JOIN DATA_WAREHOUSE.MEDALLION_GOLD.DIM_PRODUCTS P
    ON P.PRODUCT_KEY = F.PRODUCT_KEY
WHERE P.PRODUCT_KEY IS NULL OR C.CUSTOMER_KEY IS NULL;

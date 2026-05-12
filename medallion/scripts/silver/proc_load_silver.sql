/*
===============================================================================
Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================
Script Purpose:
    ETL procedure to populate MEDALLION_SILVER tables from MEDALLION_BRONZE.
    Performs cleansing, standardization, deduplication, and derived columns.

Usage:
    CALL DATA_WAREHOUSE.MEDALLION_SILVER.LOAD_SILVER();
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA MEDALLION_SILVER;

CREATE OR REPLACE PROCEDURE LOAD_SILVER()
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
    -- ================================================================
    -- Loading MEDALLION_SILVER.CRM_CUST_INFO
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.CRM_CUST_INFO;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.CRM_CUST_INFO (
        CST_ID, CST_KEY, CST_FIRSTNAME, CST_LASTNAME,
        CST_MARITAL_STATUS, CST_GNDR, CST_CREATE_DATE
    )
    SELECT
        CST_ID,
        CST_KEY,
        TRIM(CST_FIRSTNAME) AS CST_FIRSTNAME,
        TRIM(CST_LASTNAME) AS CST_LASTNAME,
        CASE
            WHEN UPPER(TRIM(CST_MARITAL_STATUS)) = 'S' THEN 'Single'
            WHEN UPPER(TRIM(CST_MARITAL_STATUS)) = 'M' THEN 'Married'
            ELSE 'n/a'
        END AS CST_MARITAL_STATUS,
        CASE
            WHEN UPPER(TRIM(CST_GNDR)) = 'F' THEN 'Female'
            WHEN UPPER(TRIM(CST_GNDR)) = 'M' THEN 'Male'
            ELSE 'n/a'
        END AS CST_GNDR,
        CST_CREATE_DATE
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY CST_ID ORDER BY CST_CREATE_DATE DESC) AS FLAG_LAST
        FROM DATA_WAREHOUSE.MEDALLION_BRONZE.CRM_CUST_INFO
        WHERE CST_ID IS NOT NULL
    ) T
    WHERE FLAG_LAST = 1;

    -- ================================================================
    -- Loading MEDALLION_SILVER.CRM_PRD_INFO
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.CRM_PRD_INFO (
        PRD_ID, CAT_ID, PRD_KEY, PRD_NM,
        PRD_COST, PRD_LINE, PRD_START_DT, PRD_END_DT
    )
    SELECT
        PRD_ID,
        REPLACE(SUBSTRING(PRD_KEY, 1, 5), '-', '_') AS CAT_ID,
        SUBSTRING(PRD_KEY, 7, LENGTH(PRD_KEY)) AS PRD_KEY,
        PRD_NM,
        COALESCE(PRD_COST, 0) AS PRD_COST,
        CASE
            WHEN UPPER(TRIM(PRD_LINE)) = 'M' THEN 'Mountain'
            WHEN UPPER(TRIM(PRD_LINE)) = 'R' THEN 'Road'
            WHEN UPPER(TRIM(PRD_LINE)) = 'S' THEN 'Other Sales'
            WHEN UPPER(TRIM(PRD_LINE)) = 'T' THEN 'Touring'
            ELSE 'n/a'
        END AS PRD_LINE,
        TRY_TO_DATE(PRD_START_DT) AS PRD_START_DT,
        DATEADD(DAY, -1,
            LEAD(TRY_TO_DATE(PRD_START_DT)) OVER (PARTITION BY SUBSTRING(PRD_KEY, 7, LENGTH(PRD_KEY)) ORDER BY TRY_TO_DATE(PRD_START_DT))
        ) AS PRD_END_DT
    FROM DATA_WAREHOUSE.MEDALLION_BRONZE.CRM_PRD_INFO;

    -- ================================================================
    -- Loading MEDALLION_SILVER.CRM_SALES_DETAILS
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.CRM_SALES_DETAILS;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.CRM_SALES_DETAILS (
        SLS_ORD_NUM, SLS_PRD_KEY, SLS_CUST_ID,
        SLS_ORDER_DT, SLS_SHIP_DT, SLS_DUE_DT,
        SLS_SALES, SLS_QUANTITY, SLS_PRICE
    )
    SELECT
        SLS_ORD_NUM,
        SLS_PRD_KEY,
        SLS_CUST_ID,
        CASE
            WHEN SLS_ORDER_DT = 0 OR LENGTH(SLS_ORDER_DT::VARCHAR) != 8 THEN NULL
            ELSE TRY_TO_DATE(SLS_ORDER_DT::VARCHAR, 'YYYYMMDD')
        END AS SLS_ORDER_DT,
        CASE
            WHEN SLS_SHIP_DT = 0 OR LENGTH(SLS_SHIP_DT::VARCHAR) != 8 THEN NULL
            ELSE TRY_TO_DATE(SLS_SHIP_DT::VARCHAR, 'YYYYMMDD')
        END AS SLS_SHIP_DT,
        CASE
            WHEN SLS_DUE_DT = 0 OR LENGTH(SLS_DUE_DT::VARCHAR) != 8 THEN NULL
            ELSE TRY_TO_DATE(SLS_DUE_DT::VARCHAR, 'YYYYMMDD')
        END AS SLS_DUE_DT,
        CASE
            WHEN SLS_SALES IS NULL OR SLS_SALES <= 0 OR SLS_SALES != SLS_QUANTITY * ABS(SLS_PRICE)
                THEN SLS_QUANTITY * ABS(SLS_PRICE)
            ELSE SLS_SALES
        END AS SLS_SALES,
        SLS_QUANTITY,
        CASE
            WHEN SLS_PRICE IS NULL OR SLS_PRICE <= 0
                THEN SLS_SALES / NULLIF(SLS_QUANTITY, 0)
            ELSE SLS_PRICE
        END AS SLS_PRICE
    FROM DATA_WAREHOUSE.MEDALLION_BRONZE.CRM_SALES_DETAILS;

    -- ================================================================
    -- Loading MEDALLION_SILVER.ERP_CUST_AZ12
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.ERP_CUST_AZ12;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.ERP_CUST_AZ12 (CID, BDATE, GEN)
    SELECT
        CASE
            WHEN CID LIKE 'NAS%' THEN SUBSTRING(CID, 4, LENGTH(CID))
            ELSE CID
        END AS CID,
        CASE
            WHEN BDATE > CURRENT_DATE() THEN NULL
            ELSE BDATE
        END AS BDATE,
        CASE
            WHEN UPPER(TRIM(GEN)) IN ('F', 'FEMALE') THEN 'Female'
            WHEN UPPER(TRIM(GEN)) IN ('M', 'MALE') THEN 'Male'
            ELSE 'n/a'
        END AS GEN
    FROM DATA_WAREHOUSE.MEDALLION_BRONZE.ERP_CUST_AZ12;

    -- ================================================================
    -- Loading MEDALLION_SILVER.ERP_LOC_A101
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.ERP_LOC_A101;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.ERP_LOC_A101 (CID, CNTRY)
    SELECT
        REPLACE(CID, '-', '') AS CID,
        CASE
            WHEN TRIM(CNTRY) = 'DE' THEN 'Germany'
            WHEN TRIM(CNTRY) IN ('US', 'USA') THEN 'United States'
            WHEN TRIM(CNTRY) = '' OR CNTRY IS NULL THEN 'n/a'
            ELSE TRIM(CNTRY)
        END AS CNTRY
    FROM DATA_WAREHOUSE.MEDALLION_BRONZE.ERP_LOC_A101;

    -- ================================================================
    -- Loading MEDALLION_SILVER.ERP_PX_CAT_G1V2
    -- ================================================================
    TRUNCATE TABLE DATA_WAREHOUSE.MEDALLION_SILVER.ERP_PX_CAT_G1V2;
    INSERT INTO DATA_WAREHOUSE.MEDALLION_SILVER.ERP_PX_CAT_G1V2 (ID, CAT, SUBCAT, MAINTENANCE)
    SELECT ID, CAT, SUBCAT, MAINTENANCE
    FROM DATA_WAREHOUSE.MEDALLION_BRONZE.ERP_PX_CAT_G1V2;

    RETURN 'Silver layer loaded successfully.';
END;
$$;

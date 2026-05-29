/*
===============================================================================
DDL Script: Information Layer - Fact Views
===============================================================================
Script Purpose:
    Creates fact views that depend on Business Vault tables (bridge table).
    Run AFTER ddl_information_layer.sql (dimensions must exist first).

    Views:
      - FACT_SALES : Sales fact using BV_BRIDGE_ORDER + raw SAT_ORDER

    Dependencies:
      - DV_INFORMATION_LAYER.DIM_CUSTOMERS (from ddl_information_layer.sql)
      - DV_INFORMATION_LAYER.DIM_PRODUCTS  (from ddl_information_layer.sql)
      - DV_BUSINESS_VAULT.BV_BRIDGE_ORDER  (from ddl_business_vault.sql)
      - DV_RAW_VAULT.SAT_ORDER
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_INFORMATION_LAYER;

-- ================================================================
-- FACT_SALES
-- ================================================================
-- Uses BV_BRIDGE_ORDER (pre-resolved business keys) joined to the
-- latest raw SAT_ORDER record. Applies date cleaning and derives
-- business metrics inline. Surrogate keys from DIM_CUSTOMERS and
-- DIM_PRODUCTS for star-schema conformance.
-- ================================================================
CREATE OR REPLACE VIEW FACT_SALES AS
WITH LATEST_ORDER AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY HK_LINK_ORDER ORDER BY LOAD_TIMESTAMP DESC) AS RN
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_ORDER
    ) WHERE RN = 1
)
SELECT
    B.ORDER_NUMBER,
    DC.CUSTOMER_SK                AS CUSTOMER_KEY,
    DP.PRODUCT_SK                 AS PRODUCT_KEY,
    CASE
        WHEN SO.SLS_ORDER_DT = 0 OR LENGTH(SO.SLS_ORDER_DT::VARCHAR) != 8 THEN NULL
        ELSE TRY_TO_DATE(SO.SLS_ORDER_DT::VARCHAR, 'YYYYMMDD')
    END                           AS ORDER_DATE,
    CASE
        WHEN SO.SLS_SHIP_DT = 0 OR LENGTH(SO.SLS_SHIP_DT::VARCHAR) != 8 THEN NULL
        ELSE TRY_TO_DATE(SO.SLS_SHIP_DT::VARCHAR, 'YYYYMMDD')
    END                           AS SHIPPING_DATE,
    CASE
        WHEN SO.SLS_DUE_DT = 0 OR LENGTH(SO.SLS_DUE_DT::VARCHAR) != 8 THEN NULL
        ELSE TRY_TO_DATE(SO.SLS_DUE_DT::VARCHAR, 'YYYYMMDD')
    END                           AS DUE_DATE,
    SO.SLS_SALES                  AS SALES_AMOUNT,
    SO.SLS_QUANTITY               AS QUANTITY,
    SO.SLS_PRICE                  AS PRICE,
    CASE
        WHEN SO.SLS_QUANTITY > 0 THEN ROUND(SO.SLS_PRICE / SO.SLS_QUANTITY, 2)
        ELSE NULL
    END                           AS UNIT_PRICE,
    CASE
        WHEN SO.SLS_ORDER_DT != 0 AND SO.SLS_SHIP_DT != 0
             AND LENGTH(SO.SLS_ORDER_DT::VARCHAR) = 8
             AND LENGTH(SO.SLS_SHIP_DT::VARCHAR) = 8
        THEN DATEDIFF('DAY',
                TRY_TO_DATE(SO.SLS_ORDER_DT::VARCHAR, 'YYYYMMDD'),
                TRY_TO_DATE(SO.SLS_SHIP_DT::VARCHAR, 'YYYYMMDD'))
        ELSE NULL
    END                           AS FULFILLMENT_DAYS,
    CASE
        WHEN SO.SLS_SALES > 1000 THEN TRUE ELSE FALSE
    END                           AS IS_HIGH_VALUE
FROM DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_BRIDGE_ORDER B
INNER JOIN LATEST_ORDER SO
    ON B.HK_LINK_ORDER = SO.HK_LINK_ORDER
LEFT JOIN DATA_WAREHOUSE.DV_INFORMATION_LAYER.DIM_CUSTOMERS DC
    ON B.CUSTOMER_NUMBER = DC.CUSTOMER_NUMBER
LEFT JOIN DATA_WAREHOUSE.DV_INFORMATION_LAYER.DIM_PRODUCTS DP
    ON B.PRODUCT_NUMBER = DP.PRODUCT_NUMBER;

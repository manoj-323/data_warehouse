/*
===============================================================================
Initial Load: Data Vault 2.0 Business Vault
===============================================================================
Script Purpose:
    One-time backfill of all Business Vault tables from existing Raw Vault data.
    Run this ONCE after ddl_business_vault.sql has created the tables.

    After this initial load, use PROC_LOAD_BUSINESS_VAULT() for incremental
    daily loads (see proc_load_business_vault.sql).

    Load order:
      1. BV_PIT_CUSTOMER   — backfill all customer satellite snapshots
      2. BV_PIT_PRODUCT    — backfill all product satellite snapshots
      3. BV_BRIDGE_ORDER   — backfill all order link records
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_BUSINESS_VAULT;

-- ================================================================
-- INITIAL LOAD: BV_PIT_CUSTOMER
-- ================================================================
-- Collects every distinct LOAD_TIMESTAMP across all 3 customer
-- satellites as snapshot points. For each snapshot, records which
-- satellite record was "current" (MAX load_ts <= snapshot).
-- ================================================================
INSERT INTO BV_PIT_CUSTOMER
WITH SNAPSHOT_TIMES AS (
    SELECT HK_CUSTOMER, LOAD_TIMESTAMP AS SNAPSHOT_TIMESTAMP
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_CRM
    UNION
    SELECT HK_CUSTOMER, LOAD_TIMESTAMP
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_DEMO
    UNION
    SELECT HK_CUSTOMER, LOAD_TIMESTAMP
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_LOC
)
SELECT
    ST.HK_CUSTOMER,
    H.CUSTOMER_KEY,
    ST.SNAPSHOT_TIMESTAMP,
    (SELECT MAX(sc.LOAD_TIMESTAMP)
     FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_CRM sc
     WHERE sc.HK_CUSTOMER = ST.HK_CUSTOMER
       AND sc.LOAD_TIMESTAMP <= ST.SNAPSHOT_TIMESTAMP
    ) AS SAT_CRM_LOAD_TS,
    (SELECT MAX(sd.LOAD_TIMESTAMP)
     FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_DEMO sd
     WHERE sd.HK_CUSTOMER = ST.HK_CUSTOMER
       AND sd.LOAD_TIMESTAMP <= ST.SNAPSHOT_TIMESTAMP
    ) AS SAT_ERP_DEMO_LOAD_TS,
    (SELECT MAX(sl.LOAD_TIMESTAMP)
     FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_LOC sl
     WHERE sl.HK_CUSTOMER = ST.HK_CUSTOMER
       AND sl.LOAD_TIMESTAMP <= ST.SNAPSHOT_TIMESTAMP
    ) AS SAT_ERP_LOC_LOAD_TS
FROM SNAPSHOT_TIMES ST
INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CUSTOMER H
    ON ST.HK_CUSTOMER = H.HK_CUSTOMER;

-- ================================================================
-- INITIAL LOAD: BV_PIT_PRODUCT
-- ================================================================
INSERT INTO BV_PIT_PRODUCT
WITH SNAPSHOT_TIMES AS (
    SELECT HK_PRODUCT, LOAD_TIMESTAMP AS SNAPSHOT_TIMESTAMP
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_PRODUCT
    UNION
    SELECT LPC.HK_PRODUCT, SC.LOAD_TIMESTAMP
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CATEGORY SC
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.LNK_PRODUCT_CATEGORY LPC
        ON SC.HK_CATEGORY = LPC.HK_CATEGORY
)
SELECT
    ST.HK_PRODUCT,
    H.PRODUCT_KEY,
    ST.SNAPSHOT_TIMESTAMP,
    (SELECT MAX(sp.LOAD_TIMESTAMP)
     FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_PRODUCT sp
     WHERE sp.HK_PRODUCT = ST.HK_PRODUCT
       AND sp.LOAD_TIMESTAMP <= ST.SNAPSHOT_TIMESTAMP
    ) AS SAT_PRODUCT_LOAD_TS,
    (SELECT MAX(sc.LOAD_TIMESTAMP)
     FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CATEGORY sc
     INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.LNK_PRODUCT_CATEGORY lpc
         ON sc.HK_CATEGORY = lpc.HK_CATEGORY
     WHERE lpc.HK_PRODUCT = ST.HK_PRODUCT
       AND sc.LOAD_TIMESTAMP <= ST.SNAPSHOT_TIMESTAMP
    ) AS SAT_CATEGORY_LOAD_TS
FROM SNAPSHOT_TIMES ST
INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_PRODUCT H
    ON ST.HK_PRODUCT = H.HK_PRODUCT;

-- ================================================================
-- INITIAL LOAD: BV_BRIDGE_ORDER
-- ================================================================
INSERT INTO BV_BRIDGE_ORDER
SELECT
    L.HK_LINK_ORDER,
    L.HK_ORDER,
    L.HK_CUSTOMER,
    L.HK_PRODUCT,
    HO.ORDER_NUMBER,
    HC.CUSTOMER_KEY   AS CUSTOMER_NUMBER,
    HP.PRODUCT_KEY    AS PRODUCT_NUMBER,
    L.LOAD_TIMESTAMP,
    L.RECORD_SOURCE
FROM DATA_WAREHOUSE.DV_RAW_VAULT.LNK_ORDER L
INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_ORDER HO
    ON L.HK_ORDER = HO.HK_ORDER
INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CUSTOMER HC
    ON L.HK_CUSTOMER = HC.HK_CUSTOMER
INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_PRODUCT HP
    ON L.HK_PRODUCT = HP.HK_PRODUCT;

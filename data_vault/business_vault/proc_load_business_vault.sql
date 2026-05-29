/*
===============================================================================
Stored Procedure: Incremental Business Vault Load
===============================================================================
Script Purpose:
    Creates PROC_LOAD_BUSINESS_VAULT() which incrementally appends NEW
    snapshot rows to PIT tables and new link records to the Bridge table.

    Call this after each Raw Vault load cycle:
      CALL DV_BUSINESS_VAULT.PROC_LOAD_BUSINESS_VAULT();

    Logic:
      - Finds satellite LOAD_TIMESTAMPs not yet present in PIT tables
      - Computes the correct satellite references for those new snapshots
      - Inserts only the new rows (WHERE NOT EXISTS)
      - Bridge table: inserts new LNK_ORDER records not yet in bridge

    Prerequisites:
      - ddl_business_vault.sql has been run (tables exist)
      - initial_load_business_vault.sql has been run (history backfilled)
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_BUSINESS_VAULT;

CREATE OR REPLACE PROCEDURE PROC_LOAD_BUSINESS_VAULT()
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
BEGIN
    -- ============================================================
    -- INCREMENTAL PIT CUSTOMER
    -- ============================================================
    INSERT INTO DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_PIT_CUSTOMER
    WITH NEW_SNAPSHOTS AS (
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
        NS.HK_CUSTOMER,
        H.CUSTOMER_KEY,
        NS.SNAPSHOT_TIMESTAMP,
        (SELECT MAX(sc.LOAD_TIMESTAMP)
         FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_CRM sc
         WHERE sc.HK_CUSTOMER = NS.HK_CUSTOMER
           AND sc.LOAD_TIMESTAMP <= NS.SNAPSHOT_TIMESTAMP
        ),
        (SELECT MAX(sd.LOAD_TIMESTAMP)
         FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_DEMO sd
         WHERE sd.HK_CUSTOMER = NS.HK_CUSTOMER
           AND sd.LOAD_TIMESTAMP <= NS.SNAPSHOT_TIMESTAMP
        ),
        (SELECT MAX(sl.LOAD_TIMESTAMP)
         FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CUSTOMER_ERP_LOC sl
         WHERE sl.HK_CUSTOMER = NS.HK_CUSTOMER
           AND sl.LOAD_TIMESTAMP <= NS.SNAPSHOT_TIMESTAMP
        )
    FROM NEW_SNAPSHOTS NS
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CUSTOMER H
        ON NS.HK_CUSTOMER = H.HK_CUSTOMER
    WHERE NOT EXISTS (
        SELECT 1 FROM DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_PIT_CUSTOMER P
        WHERE P.HK_CUSTOMER = NS.HK_CUSTOMER
          AND P.SNAPSHOT_TIMESTAMP = NS.SNAPSHOT_TIMESTAMP
    );

    -- ============================================================
    -- INCREMENTAL PIT PRODUCT
    -- ============================================================
    INSERT INTO DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_PIT_PRODUCT
    WITH NEW_SNAPSHOTS AS (
        SELECT HK_PRODUCT, LOAD_TIMESTAMP AS SNAPSHOT_TIMESTAMP
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_PRODUCT
        UNION
        SELECT LPC.HK_PRODUCT, SC.LOAD_TIMESTAMP
        FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CATEGORY SC
        INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.LNK_PRODUCT_CATEGORY LPC
            ON SC.HK_CATEGORY = LPC.HK_CATEGORY
    )
    SELECT
        NS.HK_PRODUCT,
        H.PRODUCT_KEY,
        NS.SNAPSHOT_TIMESTAMP,
        (SELECT MAX(sp.LOAD_TIMESTAMP)
         FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_PRODUCT sp
         WHERE sp.HK_PRODUCT = NS.HK_PRODUCT
           AND sp.LOAD_TIMESTAMP <= NS.SNAPSHOT_TIMESTAMP
        ),
        (SELECT MAX(sc.LOAD_TIMESTAMP)
         FROM DATA_WAREHOUSE.DV_RAW_VAULT.SAT_CATEGORY sc
         INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.LNK_PRODUCT_CATEGORY lpc
             ON sc.HK_CATEGORY = lpc.HK_CATEGORY
         WHERE lpc.HK_PRODUCT = NS.HK_PRODUCT
           AND sc.LOAD_TIMESTAMP <= NS.SNAPSHOT_TIMESTAMP
        )
    FROM NEW_SNAPSHOTS NS
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_PRODUCT H
        ON NS.HK_PRODUCT = H.HK_PRODUCT
    WHERE NOT EXISTS (
        SELECT 1 FROM DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_PIT_PRODUCT P
        WHERE P.HK_PRODUCT = NS.HK_PRODUCT
          AND P.SNAPSHOT_TIMESTAMP = NS.SNAPSHOT_TIMESTAMP
    );

    -- ============================================================
    -- INCREMENTAL BRIDGE ORDER
    -- ============================================================
    INSERT INTO DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_BRIDGE_ORDER
    SELECT
        L.HK_LINK_ORDER,
        L.HK_ORDER,
        L.HK_CUSTOMER,
        L.HK_PRODUCT,
        HO.ORDER_NUMBER,
        HC.CUSTOMER_KEY,
        HP.PRODUCT_KEY,
        L.LOAD_TIMESTAMP,
        L.RECORD_SOURCE
    FROM DATA_WAREHOUSE.DV_RAW_VAULT.LNK_ORDER L
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_ORDER HO
        ON L.HK_ORDER = HO.HK_ORDER
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_CUSTOMER HC
        ON L.HK_CUSTOMER = HC.HK_CUSTOMER
    INNER JOIN DATA_WAREHOUSE.DV_RAW_VAULT.HUB_PRODUCT HP
        ON L.HK_PRODUCT = HP.HK_PRODUCT
    WHERE NOT EXISTS (
        SELECT 1 FROM DATA_WAREHOUSE.DV_BUSINESS_VAULT.BV_BRIDGE_ORDER B
        WHERE B.HK_LINK_ORDER = L.HK_LINK_ORDER
    );

    RETURN 'Business Vault incremental load completed successfully.';
END;
$$;

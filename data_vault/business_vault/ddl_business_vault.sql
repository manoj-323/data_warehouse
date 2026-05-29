/*
===============================================================================
DDL Script: Data Vault 2.0 Business Vault - Table Definitions
===============================================================================
Script Purpose:
    Creates the physical table structures for the Business Vault.
    Run this ONCE to create the tables. Does NOT load any data.

    Tables:
      - BV_PIT_CUSTOMER   : Point-in-Time table for customer hub
      - BV_PIT_PRODUCT    : Point-in-Time table for product hub
      - BV_BRIDGE_ORDER   : Bridge table for order link

    Next steps after running this script:
      1. Run initial_load_business_vault.sql to backfill historical data
      2. Schedule proc_load_business_vault.sql for incremental daily loads
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_BUSINESS_VAULT;

-- ================================================================
-- POINT-IN-TIME (PIT) TABLE: Customer
-- ================================================================
-- One row per (customer, snapshot_timestamp). Historized — grows
-- with each raw vault load. Stores the MAX satellite LOAD_TIMESTAMP
-- from each connected satellite that was valid at that snapshot.
-- Connected satellites: SAT_CUSTOMER_CRM, SAT_CUSTOMER_ERP_DEMO,
--                       SAT_CUSTOMER_ERP_LOC
-- ================================================================
CREATE TABLE IF NOT EXISTS BV_PIT_CUSTOMER (
    HK_CUSTOMER          VARCHAR(32)    NOT NULL,
    CUSTOMER_KEY         VARCHAR(50)    NOT NULL,
    SNAPSHOT_TIMESTAMP   TIMESTAMP_NTZ  NOT NULL,
    SAT_CRM_LOAD_TS     TIMESTAMP_NTZ,
    SAT_ERP_DEMO_LOAD_TS TIMESTAMP_NTZ,
    SAT_ERP_LOC_LOAD_TS  TIMESTAMP_NTZ,
    CONSTRAINT PK_BV_PIT_CUSTOMER PRIMARY KEY (HK_CUSTOMER, SNAPSHOT_TIMESTAMP)
);

-- ================================================================
-- POINT-IN-TIME (PIT) TABLE: Product
-- ================================================================
-- Connected satellites: SAT_PRODUCT, SAT_CATEGORY (via LNK_PRODUCT_CATEGORY)
-- ================================================================
CREATE TABLE IF NOT EXISTS BV_PIT_PRODUCT (
    HK_PRODUCT           VARCHAR(32)    NOT NULL,
    PRODUCT_KEY          VARCHAR(50)    NOT NULL,
    SNAPSHOT_TIMESTAMP   TIMESTAMP_NTZ  NOT NULL,
    SAT_PRODUCT_LOAD_TS  TIMESTAMP_NTZ,
    SAT_CATEGORY_LOAD_TS TIMESTAMP_NTZ,
    CONSTRAINT PK_BV_PIT_PRODUCT PRIMARY KEY (HK_PRODUCT, SNAPSHOT_TIMESTAMP)
);

-- ================================================================
-- BRIDGE TABLE: Order
-- ================================================================
-- Pre-joins LNK_ORDER → HUB_ORDER, HUB_CUSTOMER, HUB_PRODUCT.
-- Resolves hash keys to business keys for downstream query performance.
-- ================================================================
CREATE TABLE IF NOT EXISTS BV_BRIDGE_ORDER (
    HK_LINK_ORDER   VARCHAR(32)    NOT NULL,
    HK_ORDER         VARCHAR(32)    NOT NULL,
    HK_CUSTOMER      VARCHAR(32)    NOT NULL,
    HK_PRODUCT       VARCHAR(32)    NOT NULL,
    ORDER_NUMBER     VARCHAR(50)    NOT NULL,
    CUSTOMER_NUMBER  VARCHAR(50)    NOT NULL,
    PRODUCT_NUMBER   VARCHAR(50)    NOT NULL,
    LOAD_TIMESTAMP   TIMESTAMP_NTZ  NOT NULL,
    RECORD_SOURCE    VARCHAR(50)    NOT NULL,
    CONSTRAINT PK_BV_BRIDGE_ORDER PRIMARY KEY (HK_LINK_ORDER)
);

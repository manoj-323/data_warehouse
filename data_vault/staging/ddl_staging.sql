/*
===============================================================================
DDL: Data Vault 2.0 Staging Tables
===============================================================================
Script Purpose:
    Creates staging tables in DV_STAGING with hash keys and load metadata
    columns required by Data Vault 2.0.

Usage:
    Run this script once to create the staging table structures.
    Then use proc_load_staging.sql to load data.
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_STAGING;

CREATE OR REPLACE TABLE STG_CRM_CUST_INFO (
    CST_ID              INT,
    CST_KEY             VARCHAR(50),
    CST_FIRSTNAME       VARCHAR(50),
    CST_LASTNAME        VARCHAR(50),
    CST_MARITAL_STATUS  VARCHAR(50),
    CST_GNDR            VARCHAR(50),
    CST_CREATE_DATE     DATE,
    HK_CUSTOMER         VARCHAR(32),
    HASH_DIFF           VARCHAR(32),
    RECORD_SOURCE       VARCHAR(50),
    LOAD_TIMESTAMP      TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE STG_CRM_PRD_INFO (
    PRD_ID       INT,
    PRD_KEY      VARCHAR(50),
    PRD_NM       VARCHAR(50),
    PRD_COST     INT,
    PRD_LINE     VARCHAR(50),
    PRD_START_DT VARCHAR(50),
    PRD_END_DT   VARCHAR(50),
    CAT_ID       VARCHAR(50),
    CLEAN_PRD_KEY VARCHAR(50),
    HK_PRODUCT   VARCHAR(32),
    HASH_DIFF    VARCHAR(32),
    RECORD_SOURCE VARCHAR(50),
    LOAD_TIMESTAMP TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE STG_CRM_SALES_DETAILS (
    SLS_ORD_NUM  VARCHAR(50),
    SLS_PRD_KEY  VARCHAR(50),
    SLS_CUST_ID  INT,
    SLS_ORDER_DT INT,
    SLS_SHIP_DT  INT,
    SLS_DUE_DT   INT,
    SLS_SALES    INT,
    SLS_QUANTITY INT,
    SLS_PRICE    INT,
    HK_ORDER     VARCHAR(32),
    HK_CUSTOMER  VARCHAR(32),
    HK_PRODUCT   VARCHAR(32),
    HK_LINK_ORDER VARCHAR(32),
    HASH_DIFF    VARCHAR(32),
    RECORD_SOURCE VARCHAR(50),
    LOAD_TIMESTAMP TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE STG_ERP_CUST_AZ12 (
    CID    VARCHAR(50),
    BDATE  DATE,
    GEN    VARCHAR(50),
    CLEAN_CID VARCHAR(50),
    HK_CUSTOMER VARCHAR(32),
    HASH_DIFF   VARCHAR(32),
    RECORD_SOURCE VARCHAR(50),
    LOAD_TIMESTAMP TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE STG_ERP_LOC_A101 (
    CID    VARCHAR(50),
    CNTRY  VARCHAR(50),
    CLEAN_CID VARCHAR(50),
    HK_CUSTOMER VARCHAR(32),
    HASH_DIFF   VARCHAR(32),
    RECORD_SOURCE VARCHAR(50),
    LOAD_TIMESTAMP TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE STG_ERP_PX_CAT_G1V2 (
    ID           VARCHAR(50),
    CAT          VARCHAR(50),
    SUBCAT       VARCHAR(50),
    MAINTENANCE  VARCHAR(50),
    HK_CATEGORY  VARCHAR(32),
    HASH_DIFF    VARCHAR(32),
    RECORD_SOURCE VARCHAR(50),
    LOAD_TIMESTAMP TIMESTAMP_NTZ
);

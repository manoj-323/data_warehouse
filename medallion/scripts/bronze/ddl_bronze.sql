/*
===============================================================================
DDL Script: Create Bronze Tables (Medallion Architecture)
===============================================================================
Script Purpose:
    Creates tables in the MEDALLION_BRONZE schema.
    Bronze tables mirror the raw CSV structure with no transformations.
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA MEDALLION_BRONZE;

CREATE OR REPLACE TABLE CRM_CUST_INFO (
    CST_ID              INT,
    CST_KEY             VARCHAR(50),
    CST_FIRSTNAME       VARCHAR(50),
    CST_LASTNAME        VARCHAR(50),
    CST_MARITAL_STATUS  VARCHAR(50),
    CST_GNDR            VARCHAR(50),
    CST_CREATE_DATE     DATE
);

CREATE OR REPLACE TABLE CRM_PRD_INFO (
    PRD_ID       INT,
    PRD_KEY      VARCHAR(50),
    PRD_NM       VARCHAR(50),
    PRD_COST     INT,
    PRD_LINE     VARCHAR(50),
    PRD_START_DT VARCHAR(50),
    PRD_END_DT   VARCHAR(50)
);

CREATE OR REPLACE TABLE CRM_SALES_DETAILS (
    SLS_ORD_NUM  VARCHAR(50),
    SLS_PRD_KEY  VARCHAR(50),
    SLS_CUST_ID  INT,
    SLS_ORDER_DT INT,
    SLS_SHIP_DT  INT,
    SLS_DUE_DT   INT,
    SLS_SALES    INT,
    SLS_QUANTITY INT,
    SLS_PRICE    INT
);

CREATE OR REPLACE TABLE ERP_LOC_A101 (
    CID    VARCHAR(50),
    CNTRY  VARCHAR(50)
);

CREATE OR REPLACE TABLE ERP_CUST_AZ12 (
    CID    VARCHAR(50),
    BDATE  DATE,
    GEN    VARCHAR(50)
);

CREATE OR REPLACE TABLE ERP_PX_CAT_G1V2 (
    ID           VARCHAR(50),
    CAT          VARCHAR(50),
    SUBCAT       VARCHAR(50),
    MAINTENANCE  VARCHAR(50)
);

/*
===============================================================================
DDL Script: Data Vault 2.0 Raw Vault - Hubs, Links, Satellites
===============================================================================
Script Purpose:
    Creates all Raw Vault entities in the DV_RAW_VAULT schema:
    - Hubs: HUB_CUSTOMER, HUB_PRODUCT, HUB_ORDER, HUB_CATEGORY
    - Links: LNK_ORDER (Customer-Product-Order relationship)
    - Satellites: SAT_CUSTOMER_CRM, SAT_CUSTOMER_ERP_DEMO, SAT_CUSTOMER_ERP_LOC,
                  SAT_PRODUCT, SAT_ORDER, SAT_CATEGORY
===============================================================================
*/

USE DATABASE DATA_WAREHOUSE;
USE SCHEMA DV_RAW_VAULT;

-- ================================================================
-- HUBS
-- ================================================================

-- HUB: Core business entity for Customers. Stores unique customer business keys.
-- Each row represents a distinct customer identified across all source systems.
CREATE OR REPLACE TABLE HUB_CUSTOMER (
    HK_CUSTOMER     VARCHAR(32) NOT NULL,
    CUSTOMER_KEY    VARCHAR(50) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_HUB_CUSTOMER PRIMARY KEY (HK_CUSTOMER)
);

-- HUB: Core business entity for Products. Stores unique product business keys.
-- Each row represents a distinct product identified across all source systems.
CREATE OR REPLACE TABLE HUB_PRODUCT (
    HK_PRODUCT      VARCHAR(32) NOT NULL,
    PRODUCT_KEY     VARCHAR(50) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_HUB_PRODUCT PRIMARY KEY (HK_PRODUCT)
);

-- HUB: Core business entity for Orders. Stores unique order business keys.
-- Each row represents a distinct order number identified across all source systems.
CREATE OR REPLACE TABLE HUB_ORDER (
    HK_ORDER        VARCHAR(32) NOT NULL,
    ORDER_NUMBER    VARCHAR(50) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_HUB_ORDER PRIMARY KEY (HK_ORDER)
);

-- HUB: Core business entity for Product Categories. Stores unique category business keys.
-- Each row represents a distinct product category.
CREATE OR REPLACE TABLE HUB_CATEGORY (
    HK_CATEGORY     VARCHAR(32) NOT NULL,
    CATEGORY_ID     VARCHAR(50) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_HUB_CATEGORY PRIMARY KEY (HK_CATEGORY)
);

-- ================================================================
-- LINKS
-- ================================================================

-- LINK: Captures the 3-way relationship between Customer, Product, and Order.
-- Each row represents one order line item — which customer ordered which product in which order.
CREATE OR REPLACE TABLE LNK_ORDER (
    HK_LINK_ORDER   VARCHAR(32) NOT NULL,
    HK_ORDER        VARCHAR(32) NOT NULL,
    HK_CUSTOMER     VARCHAR(32) NOT NULL,
    HK_PRODUCT      VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_LNK_ORDER PRIMARY KEY (HK_LINK_ORDER)
);

-- LINK: Captures the relationship between Products and Categories.
-- Each row represents a product's assignment to a category.
CREATE OR REPLACE TABLE LNK_PRODUCT_CATEGORY (
    HK_LINK_PROD_CAT VARCHAR(32) NOT NULL,
    HK_PRODUCT       VARCHAR(32) NOT NULL,
    HK_CATEGORY      VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP   TIMESTAMP_NTZ NOT NULL,
    RECORD_SOURCE    VARCHAR(50) NOT NULL,
    CONSTRAINT PK_LNK_PRODUCT_CATEGORY PRIMARY KEY (HK_LINK_PROD_CAT)
);

-- ================================================================
-- SATELLITES
-- ================================================================

-- SATELLITE: Stores descriptive/contextual attributes for Customers sourced from CRM.
-- Tracks historical changes to customer name, gender, marital status, and creation date.
CREATE OR REPLACE TABLE SAT_CUSTOMER_CRM (
    HK_CUSTOMER         VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP      TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF           VARCHAR(32) NOT NULL,
    CST_ID              INT,
    CST_FIRSTNAME       VARCHAR(50),
    CST_LASTNAME        VARCHAR(50),
    CST_MARITAL_STATUS  VARCHAR(50),
    CST_GNDR            VARCHAR(50),
    CST_CREATE_DATE     DATE,
    RECORD_SOURCE       VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_CUSTOMER_CRM PRIMARY KEY (HK_CUSTOMER, LOAD_TIMESTAMP)
);

-- SATELLITE: Stores demographic attributes for Customers sourced from ERP.
-- Tracks historical changes to customer birthdate and gender from the ERP system.
CREATE OR REPLACE TABLE SAT_CUSTOMER_ERP_DEMO (
    HK_CUSTOMER     VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF       VARCHAR(32) NOT NULL,
    BDATE           DATE,
    GEN             VARCHAR(50),
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_CUSTOMER_ERP_DEMO PRIMARY KEY (HK_CUSTOMER, LOAD_TIMESTAMP)
);

-- SATELLITE: Stores location attributes for Customers sourced from ERP.
-- Tracks historical changes to customer country/location from the ERP system.
CREATE OR REPLACE TABLE SAT_CUSTOMER_ERP_LOC (
    HK_CUSTOMER     VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF       VARCHAR(32) NOT NULL,
    CNTRY           VARCHAR(50),
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_CUSTOMER_ERP_LOC PRIMARY KEY (HK_CUSTOMER, LOAD_TIMESTAMP)
);

-- SATELLITE: Stores descriptive attributes for Products.
-- Tracks historical changes to product name, cost, product line, and date ranges.
CREATE OR REPLACE TABLE SAT_PRODUCT (
    HK_PRODUCT      VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF       VARCHAR(32) NOT NULL,
    PRD_ID          INT,
    PRD_NM          VARCHAR(50),
    PRD_COST        INT,
    PRD_LINE        VARCHAR(50),
    PRD_START_DT    VARCHAR(50),
    PRD_END_DT      VARCHAR(50),
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_PRODUCT PRIMARY KEY (HK_PRODUCT, LOAD_TIMESTAMP)
);

-- SATELLITE: Stores descriptive/transactional attributes for the Order link.
-- Tracks historical changes to order dates, sales amounts, quantities, and prices.
CREATE OR REPLACE TABLE SAT_ORDER (
    HK_LINK_ORDER   VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF       VARCHAR(32) NOT NULL,
    SLS_ORDER_DT    INT,
    SLS_SHIP_DT     INT,
    SLS_DUE_DT      INT,
    SLS_SALES       INT,
    SLS_QUANTITY    INT,
    SLS_PRICE       INT,
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_ORDER PRIMARY KEY (HK_LINK_ORDER, LOAD_TIMESTAMP)
);

-- SATELLITE: Stores descriptive attributes for Categories.
-- Tracks historical changes to category name, subcategory, and maintenance info.
CREATE OR REPLACE TABLE SAT_CATEGORY (
    HK_CATEGORY     VARCHAR(32) NOT NULL,
    LOAD_TIMESTAMP  TIMESTAMP_NTZ NOT NULL,
    HASH_DIFF       VARCHAR(32) NOT NULL,
    CAT             VARCHAR(50),
    SUBCAT          VARCHAR(50),
    MAINTENANCE     VARCHAR(50),
    RECORD_SOURCE   VARCHAR(50) NOT NULL,
    CONSTRAINT PK_SAT_CATEGORY PRIMARY KEY (HK_CATEGORY, LOAD_TIMESTAMP)
);

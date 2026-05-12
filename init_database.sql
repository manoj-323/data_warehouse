/*
=============================================================
Snowflake: Initialize Data Warehouse Database, Schemas, Stage & File Formats
=============================================================
Script Purpose:
    This script creates the DATA_WAREHOUSE database in Snowflake,
    sets up schemas for both Medallion and Data Vault 2.0 architectures,
    creates an internal stage for CSV uploads, and defines file formats.

CSV Files to Upload to @DATA_WAREHOUSE.STAGING.CSV_STAGE:
    Source CRM:
        - cust_info.csv
        - prd_info.csv
        - sales_details.csv
    Source ERP:
        - loc_a101.csv
        - cust_az12.csv
        - px_cat_g1v2.csv

WARNING:
    Running this script will drop the entire DATA_WAREHOUSE database if it exists.
    All data will be permanently deleted. Proceed with caution.
=============================================================
*/

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;

DROP DATABASE IF EXISTS DATA_WAREHOUSE;
CREATE DATABASE DATA_WAREHOUSE;
USE DATABASE DATA_WAREHOUSE;

-- =============================================================
-- Staging Schema (shared): Internal stage + file formats
-- =============================================================
CREATE SCHEMA STAGING;

CREATE OR REPLACE FILE FORMAT STAGING.CSV_FORMAT
    TYPE = 'CSV'
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    SKIP_HEADER = 1
    NULL_IF = ('', 'NULL', 'null')
    TRIM_SPACE = TRUE;

CREATE OR REPLACE STAGE STAGING.CSV_STAGE
    FILE_FORMAT = STAGING.CSV_FORMAT;

-- =============================================================
-- Medallion Architecture Schemas
-- =============================================================
CREATE SCHEMA MEDALLION_BRONZE;
CREATE SCHEMA MEDALLION_SILVER;
CREATE SCHEMA MEDALLION_GOLD;

-- =============================================================
-- Data Vault 2.0 Architecture Schemas
-- =============================================================
CREATE SCHEMA DV_STAGING;
CREATE SCHEMA DV_RAW_VAULT;
CREATE SCHEMA DV_BUSINESS_VAULT;

/*
=============================================================
After running this script, upload your 6 CSV files to the @DATA_WAREHOUSE.STAGING.CSV_STAGE
=============================================================
*/

/* ============================================================
   Project  : Retail Sales Performance Analysis
   File     : 01_database_setup.sql
   Purpose  : Create the database and verify the raw data import
   Tool     : SQL Server (SSMS)
   ============================================================ */

-- Step 1: Create the database
CREATE DATABASE Retail_project;
GO

USE Retail_project;
GO

-- Step 2: Import the CSV file manually
-- In SSMS: right-click Retail_project > Tasks > Import Flat File
-- Table name: Superstore_raw | Schema: dbo

-- Step 3: Verify the import
SELECT TOP 10 * FROM Superstore_raw;

SELECT COUNT(*) AS total_rows FROM Superstore_raw;

-- Step 4: Check the structure of the raw table
SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Superstore_raw';




/* ============================================================
   Project  : Retail Sales Performance Analysis
   File     : 02_data_cleaning.sql
   Purpose  : Run data quality checks and create the clean table
   Note     : Superstore_raw is never modified. All cleaning is
              done on a new table called Superstore_clean.
   ============================================================ */

USE Retail_project;
GO

-- ------------------------------------------------------------
-- Step 1: Data quality checks on the raw table
-- ------------------------------------------------------------

-- 1.1 NULL check on key columns
SELECT
    SUM(CASE WHEN Sales       IS NULL THEN 1 ELSE 0 END) AS null_sales,
    SUM(CASE WHEN Profit      IS NULL THEN 1 ELSE 0 END) AS null_profit,
    SUM(CASE WHEN Customer_ID IS NULL THEN 1 ELSE 0 END) AS null_customer,
    SUM(CASE WHEN Order_Date  IS NULL THEN 1 ELSE 0 END) AS null_orderdate
FROM Superstore_raw;

-- 1.2 Duplicate check (Row_ID is the unique identifier)
-- Note: one Order_ID can appear many times because an order
-- can contain multiple products.
SELECT Row_ID, COUNT(*) AS cnt
FROM Superstore_raw
GROUP BY Row_ID
HAVING COUNT(*) > 1;

-- ------------------------------------------------------------
-- Step 2: Create the clean table
-- ------------------------------------------------------------
DROP TABLE IF EXISTS Superstore_clean;
GO

SELECT
    Row_ID,
    Order_ID,
    TRY_CONVERT(date, Order_Date) AS Order_Date,
    TRY_CONVERT(date, Ship_Date)  AS Ship_Date,
    TRIM(Ship_Mode)               AS Ship_Mode,
    Customer_ID,
    TRIM(Customer_Name)           AS Customer_Name,
    Segment,
    Country,
    City,
    State,
    CAST(Postal_Code AS VARCHAR(10)) AS Postal_Code,
    Region,
    Product_ID,
    Category,
    Sub_Category,
    Product_Name,
    CAST(Sales    AS DECIMAL(10,2)) AS Sales,
    Quantity,
    CAST(Discount AS DECIMAL(4,2))  AS Discount,
    CAST(Profit   AS DECIMAL(10,2)) AS Profit
INTO Superstore_clean
FROM Superstore_raw;
GO

-- ------------------------------------------------------------
-- Step 3: Handle the missing value (1 record with NULL Profit)
-- ------------------------------------------------------------

-- Inspect the record first
SELECT * FROM Superstore_clean WHERE Profit IS NULL;

-- Remove it (1 row has no impact on the analysis)
DELETE FROM Superstore_clean WHERE Profit IS NULL;

-- ------------------------------------------------------------
-- Step 4: Verify the cleaning
-- ------------------------------------------------------------
SELECT COUNT(*) AS clean_rows FROM Superstore_clean;
SELECT COUNT(*) AS raw_rows   FROM Superstore_raw;

SELECT TOP 10 * FROM Superstore_clean;
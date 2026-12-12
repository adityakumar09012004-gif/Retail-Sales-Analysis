# Retail Sales Performance Analysis | SQL Server + Power BI

**Author:** Aditya Kumar  
**Tools:** SQL Server (SSMS), Power BI, Excel  
**Dataset:** Superstore Sales Dataset (Kaggle)

---

## 1. Project Overview
This project analyzes retail sales data from a Superstore company to evaluate overall business performance, identify the most and least profitable categories and regions, and recommend data-backed actions to improve profitability.

The workflow covers the complete data analyst lifecycle: importing raw data, cleaning and standardizing it in SQL Server, answering 10 core business questions with SQL queries, and presenting the findings in an interactive Power BI dashboard.

---

## 2. Business Objectives
* Measure overall business KPIs: total sales, profit, orders, customers, and profit margin.
* Identify which categories, sub-categories, and regions drive profit.
* Pinpoint loss-making sub-categories and investigate root causes (such as heavy discounting).
* Track year-over-year (YoY) and month-over-month (MoM) sales and profit trends.
* Deliver clear, actionable business recommendations to recover lost profit.

---

## 3. Dataset Description

| Item | Details |
| :--- | :--- |
| **Source** | Kaggle – Superstore Sales Dataset |
| **Type** | Transaction-level retail sales data (~10,000 rows) |
| **Time Period** | 2014 – 2017 |
| **Key Columns** | `Row_ID`, `Order_ID`, `Order_Date`, `Ship_Date`, `Ship_Mode`, `Customer_ID`, `Customer_Name`, `Segment`, `Country`, `City`, `State`, `Postal_Code`, `Region`, `Product_ID`, `Category`, `Sub_Category`, `Product_Name`, `Sales`, `Quantity`, `Discount`, `Profit` |

> **Note:** One `Order_ID` can have multiple rows because a single order may contain several products. `Row_ID` is the unique row identifier.

---

## 4. Database Setup
Created a new database in SQL Server Management Studio (SSMS):

```sql
CREATE DATABASE Retail_project;
```

Imported the CSV file using **Tasks > Import Flat File** into the table `Superstore_raw`, then verified the import:

```sql
SELECT TOP 10 * FROM Superstore_raw;
SELECT COUNT(*) AS total_rows FROM Superstore_raw;
```

*The raw table (`Superstore_raw`) is preserved untouched. All cleaning and analysis are performed on a separate `Superstore_clean` table.*

---

## 5. Data Cleaning

### 5.1 Data Quality Checks
```sql
-- Check data types
SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Superstore_raw';

-- Check NULL values in key columns
SELECT
  SUM(CASE WHEN Sales       IS NULL THEN 1 ELSE 0 END) AS null_sales,
  SUM(CASE WHEN Profit      IS NULL THEN 1 ELSE 0 END) AS null_profit,
  SUM(CASE WHEN Customer_ID IS NULL THEN 1 ELSE 0 END) AS null_customer,
  SUM(CASE WHEN Order_Date  IS NULL THEN 1 ELSE 0 END) AS null_orderdate
FROM Superstore_raw;

-- Check duplicate records
SELECT Row_ID, COUNT(*) AS cnt
FROM Superstore_raw
GROUP BY Row_ID
HAVING COUNT(*) > 1;
```
**Findings:** Only 1 record had a `NULL` value in the `Profit` column. No other key columns had missing values, and no duplicate `Row_ID` records were found.

### 5.2 Creating the Clean Table
```sql
SELECT
  Row_ID,
  Order_ID,
  TRY_CONVERT(date, Order_Date) AS Order_Date,
  TRY_CONVERT(date, Ship_Date)  AS Ship_Date,
  TRIM(Ship_Mode)     AS Ship_Mode,
  Customer_ID,
  TRIM(Customer_Name) AS Customer_Name,
  Segment, Country, City, State,
  CAST(Postal_Code AS VARCHAR(10)) AS Postal_Code,
  Region, Product_ID, Category, Sub_Category,
  Product_Name,
  CAST(Sales    AS DECIMAL(10,2)) AS Sales,
  Quantity,
  CAST(Discount AS DECIMAL(4,2))  AS Discount,
  CAST(Profit   AS DECIMAL(10,2)) AS Profit
INTO Superstore_clean
FROM Superstore_raw;
```

### 5.3 Handling the Missing Value
```sql
-- Inspect the record first
SELECT * FROM Superstore_clean WHERE Profit IS NULL;

-- Remove it (1 row out of ~10,000 has no impact on the analysis)
DELETE FROM Superstore_clean WHERE Profit IS NULL;

-- Verify row counts
SELECT COUNT(*) AS clean_rows FROM Superstore_clean;
SELECT COUNT(*) AS raw_rows   FROM Superstore_raw;
```

### 5.4 Cleaning Summary

| Step | Action Taken |
| :--- | :--- |
| **Date Columns** | Converted text to proper `DATE` type using `TRY_CONVERT` |
| **Numeric Columns** | Cast `Sales`, `Profit`, and `Discount` to 2 decimal places |
| **Text Columns** | Trimmed extra whitespace from `Ship_Mode` and `Customer_Name` |
| **Missing Values** | Removed 1 record with missing `Profit` |
| **Raw Data** | Preserved untouched in `Superstore_raw` |

---

## 6. Business Analysis (SQL Queries)

### Q1. What are the overall business KPIs?
```sql
SELECT
  COUNT(DISTINCT Order_ID)    AS total_orders,
  COUNT(DISTINCT Customer_ID) AS total_customers,
  SUM(Sales)  AS total_sales,
  SUM(Profit) AS total_profit,
  ROUND(SUM(Profit) * 100.0 / SUM(Sales), 2) AS profit_margin_pct
FROM Superstore_clean;
```
**Insight:** The business generated **$2.30M** in sales and **$286.82K** in profit across **5,009 orders** and **793 customers**, yielding an overall profit margin of **12.49%**.

---

### Q2. Which category earns the most profit?
```sql
SELECT Category, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY Category
ORDER BY profit DESC;
```
**Insight:** **Technology** is the most profitable category ($145.5K profit, ~17.4% margin), followed by **Office Supplies** ($122.5K profit, ~17.0% margin). **Furniture** generated similar sales ($741K) but only $18.9K in profit (~2.5% margin), making it the weakest category.

---

### Q3. How do regions perform?
```sql
SELECT Region, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY Region
ORDER BY sales DESC;
```
**Insight:** **West** ($0.73M sales, $0.11M profit) and **East** ($0.68M sales, $0.09M profit) are the top-performing regions. **Central** generated $0.50M in sales but only $0.04M in profit—lower than **South** ($0.05M profit on $0.39M sales)—indicating significantly weaker margins in the Central region.

---

### Q4. Which sub-categories are making a loss?
```sql
SELECT Sub_Category, SUM(Profit) AS total_profit
FROM Superstore_clean
GROUP BY Sub_Category
HAVING SUM(Profit) < 0
ORDER BY total_profit;
```
**Insight:** Three sub-categories lose money: **Tables (-$17.3K)**, **Bookcases (-$3.5K)**, and **Supplies (-$1.2K)**. Both Tables and Bookcases belong to Furniture, explaining why that category's margin is so low.

---

### Q5. How have sales and profit changed year by year?
```sql
SELECT YEAR(Order_Date) AS yr, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY YEAR(Order_Date)
ORDER BY yr;
```
**Insight:** Sales grew **51%** from $484K in 2014 to $732K in 2017, while profit nearly doubled from $49.5K to $93.9K. After a slight dip in 2015 (-2.8%), sales grew 29.5% in 2016 and 20.2% in 2017, maintaining a steady 10–13% margin.

---

### Q6. What are the top 3 products by sales in each region? *(Window Function: `RANK`)*
```sql
SELECT Region, Product_Name, total_sales, rnk
FROM (
    SELECT
        Region,
        Product_Name,
        SUM(Sales) AS total_sales,
        RANK() OVER (PARTITION BY Region ORDER BY SUM(Sales) DESC) AS rnk
    FROM Superstore_clean
    GROUP BY Region, Product_Name
) t
WHERE rnk <= 3
ORDER BY Region, rnk;
```
**Insight:** The **Canon imageCLASS 2200 Advanced Copier** is the #1 product in three of four regions (Central, East, and West). In the South, the **Cisco TelePresence System EX90** leads. High-ticket Technology items dominate top sales across all regions.

---

### Q7. What is the month-over-month sales growth? *(Window Function: `LAG` + CTE)*
```sql
WITH monthly_sales AS (
    SELECT
        YEAR(Order_Date)  AS yr,
        MONTH(Order_Date) AS mth,
        SUM(Sales)        AS total_sales
    FROM Superstore_clean
    GROUP BY YEAR(Order_Date), MONTH(Order_Date)
)
SELECT
    yr, mth, total_sales,
    LAG(total_sales) OVER (ORDER BY yr, mth) AS prev_month_sales,
    ROUND(
        (total_sales - LAG(total_sales) OVER (ORDER BY yr, mth)) * 100.0
        / NULLIF(LAG(total_sales) OVER (ORDER BY yr, mth), 0), 2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY yr, mth;
```
**Insight:** Monthly sales are strongly seasonal. Sales consistently spike in **March, September, and November**, followed by sharp post-peak drops—highlighting the need for seasonal inventory and campaign planning.

---

### Q8. How does discount affect profit?
```sql
SELECT
    CASE
        WHEN Discount = 0     THEN 'No Discount'
        WHEN Discount <= 0.20 THEN 'Low (up to 20%)'
        WHEN Discount <= 0.40 THEN 'Medium (21-40%)'
        ELSE                       'High (above 40%)'
    END AS discount_band,
    COUNT(*)    AS total_rows,
    SUM(Sales)  AS total_sales,
    SUM(Profit) AS total_profit
FROM Superstore_clean
GROUP BY
    CASE
        WHEN Discount = 0     THEN 'No Discount'
        WHEN Discount <= 0.20 THEN 'Low (up to 20%)'
        WHEN Discount <= 0.40 THEN 'Medium (21-40%)'
        ELSE                       'High (above 40%)'
    END
ORDER BY total_profit DESC;
```

| Discount Band | Order Lines | Sales | Profit | Margin |
| :--- | :---: | :---: | :---: | :---: |
| **No Discount** | 4,798 | $1,087,908 | $320,987 | 29.5% |
| **Low (up to 20%)** | 3,803 | $846,522 | $100,786 | 11.9% |
| **Medium (21–40%)** | 460 | $234,138 | -$35,818 | -15.3% |
| **High (above 40%)** | 932 | $127,910 | -$99,139 | -77.5% |

**Insight:** Profit drops sharply as discounts increase. Discounts above 20% apply to only ~14% of order lines (1,392 lines) yet caused a combined loss of **~$135K**—the single biggest profit leak in the business.

---

### Q9. What is the repeat purchase rate? *(CTE)*
```sql
WITH customer_orders AS (
    SELECT Customer_ID, COUNT(DISTINCT Order_ID) AS order_count
    FROM Superstore_clean
    GROUP BY Customer_ID
)
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
        AS repeat_purchase_rate_pct
FROM customer_orders;
```
**Insight:** **781 of 793 customers (98.49%)** placed more than one order over the four-year period, showing a loyal customer base. Focus should therefore be on improving profit per order rather than heavy retention spend.

---

### Q10. Who are the top 5 customers by sales?
```sql
SELECT TOP 5
    Customer_ID, Customer_Name,
    SUM(Sales)  AS total_spent,
    SUM(Profit) AS total_profit
FROM Superstore_clean
GROUP BY Customer_ID, Customer_Name
ORDER BY total_spent DESC;
```
**Insight:** The top customer by sales, **Sean Miller**, generated $25.0K in sales but a **net loss of -$1.98K**, whereas the other four top customers were all profitable ($4.7K to $9.0K).

**Follow-up Analysis (Root Cause):**
```sql
SELECT Sub_Category, SUM(Sales) AS sales, SUM(Profit) AS profit,
       ROUND(AVG(Discount), 2) AS avg_discount
FROM Superstore_clean
WHERE Customer_ID = 'SM-20320'
GROUP BY Sub_Category
ORDER BY profit;
```
**Insight:** Sean Miller's loss came primarily from **Machines** ($23.5K sales, -$1.83K loss) sold at an average discount of **50%**, reinforcing that excessive discounting destroys profitability even on high-revenue accounts.

---

## 7. Key Findings & Business Recommendations

### Key Findings
1. **Steady Growth:** Sales rose 51% (2014–2017) and profit nearly doubled, with an overall margin of 12.49%.
2. **Furniture Margin Drag:** Furniture operates at just a 2.5% margin due to losses in **Tables (-$17.3K)** and **Bookcases (-$3.5K)**, compared to ~17% margins in Technology and Office Supplies.
3. **Discounting is the Primary Profit Leak:** Orders discounted above 20% represent ~14% of order lines but caused **~$135K in total losses**.
4. **High Sales ≠ High Profit:** The #1 customer by revenue is unprofitable due to 50% average discounts on Machines.
5. **High Repeat Ordering:** 98.49% of customers placed multiple orders, making margin optimization a higher priority than customer acquisition.

### Recommendations
* **Cap Discounts at 20%:** Implement a 20% discount ceiling and require manager approval for higher discounts, especially on Tables, Bookcases, and Machines.
* **Review Furniture Pricing & Supplier Costs:** Re-evaluate pricing and vendor costs for Tables and Bookcases, which lose money even at moderate discount levels.
* **Prioritize High-Margin Categories:** Focus marketing and inventory investment on Technology and Office Supplies (~17% margin).
* **Plan for Seasonality:** Align inventory and promotional campaigns around peak months (March, September–November).
* **Track Customer-Level Profitability:** Monitor net profit per account—not just revenue—to prevent serving large accounts at a loss.

---

## 8. Power BI Dashboard
The cleaned SQL Server table (`Superstore_clean`) was connected to Power BI Desktop in **Import mode** to build an interactive one-page executive dashboard.

![Retail Sales Performance Dashboard](dashboard/screenshots/dashboard.png)

### Dashboard Features
* **KPI Cards:** Total Sales ($2.30M), Total Profit ($286.82K), Profit Margin % (12.49%), and Total Orders (5,009)
* **Profit by Sub-Category:** Highlights loss-making Tables, Bookcases, and Supplies in red
* **Profit by Category:** Compares Technology, Office Supplies, and Furniture
* **Regional Performance:** Clustered bar chart comparing Sales and Profit across West, East, Central, and South
* **Profit by Discount Band:** Clearly visualizes the ~$135K loss from Medium and High discount bands
* **Yearly Trend:** Tracks Sales and Profit growth from 2014 to 2017
* **Interactive Slicers:** Dynamic filtering by **Year** and **Region**

### DAX Formulas Used
```dax
Total Sales     = SUM(Superstore_clean[Sales])
Total Profit    = SUM(Superstore_clean[Profit])
Profit Margin % = DIVIDE([Total Profit], [Total Sales])
Total Orders    = DISTINCTCOUNT(Superstore_clean[Order_ID])

Discount Band =
SWITCH(
    TRUE(),
    Superstore_clean[Discount] = 0,    "No Discount",
    Superstore_clean[Discount] <= 0.2, "Low (up to 20%)",
    Superstore_clean[Discount] <= 0.4, "Medium (21-40%)",
    "High (above 40%)"
)
```

---

## 9. Skills Demonstrated
* **SQL Server (SSMS):** Database setup, flat file import, data cleaning (`TRY_CONVERT`, `CAST`, `TRIM`), data quality checks (`NULL`/duplicate audits), aggregations, `GROUP BY`, `HAVING`, `CASE` statements, CTEs, and Window Functions (`RANK`, `LAG`).
* **Power BI:** SQL Server integration, DAX measures & calculated columns, conditional formatting, interactive slicers, and executive dashboard design.
* **Business Analytics:** Root-cause analysis, margin evaluation, and data-backed recommendation writing.

---

## 10. Repository Structure
```text
Retail-Sales-Analysis/
├── README.md
├── data/
│   └── Superstore.csv
├── sql/
│   ├── 01_database_setup.sql
│   ├── 02_data_cleaning.sql
│   └── 03_business_queries.sql
└── dashboard/
    ├── Retail_Sales_Dashboard.pbix
    └── screenshots/
        └── dashboard.png
```

---

## 11. Contact
* **LinkedIn:** [Aditya Kumar](https://www.linkedin.com/in/aditya-kumar-4ba67925a)
* **GitHub:** [adityakumar09012004-gif](https://github.com/adityakumar09012004-gif)

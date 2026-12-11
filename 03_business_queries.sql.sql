/* ============================================================
   Project  : Retail Sales Performance Analysis
   File     : 03_business_queries.sql
   Purpose  : Answer business questions using the clean table
   Section A: Core analysis (Q1 - Q5)
   Section B: Advanced analysis (Q6 - Q10)
   ============================================================ */

USE Retail_project;
GO

/* ============================================================
   SECTION A: CORE ANALYSIS
   ============================================================ */

-- Q1. What are the overall business KPIs?
SELECT
    COUNT(DISTINCT Order_ID)    AS total_orders,
    COUNT(DISTINCT Customer_ID) AS total_customers,
    SUM(Sales)                  AS total_sales,
    SUM(Profit)                 AS total_profit,
    ROUND(SUM(Profit) * 100.0 / SUM(Sales), 2) AS profit_margin_pct
FROM Superstore_clean;

-- Q2. Which category earns the most profit?
SELECT Category, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY Category
ORDER BY profit DESC;

-- Q3. How do regions perform?
SELECT Region, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY Region
ORDER BY sales DESC;

-- Q4. Which sub-categories are making a loss?
SELECT Sub_Category, SUM(Profit) AS total_profit
FROM Superstore_clean
GROUP BY Sub_Category
HAVING SUM(Profit) < 0
ORDER BY total_profit;

-- Q5. How have sales and profit changed year by year?
SELECT YEAR(Order_Date) AS yr, SUM(Sales) AS sales, SUM(Profit) AS profit
FROM Superstore_clean
GROUP BY YEAR(Order_Date)
ORDER BY yr;

/* ============================================================
   SECTION B: ADVANCED ANALYSIS
   ============================================================ */

-- Q6. Top 3 products by sales in each region (Window Function: RANK)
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

-- Q7. Month-over-month sales growth (Window Function: LAG + CTE)
WITH monthly_sales AS (
    SELECT
        YEAR(Order_Date)  AS yr,
        MONTH(Order_Date) AS mth,
        SUM(Sales)        AS total_sales
    FROM Superstore_clean
    GROUP BY YEAR(Order_Date), MONTH(Order_Date)
)
SELECT
    yr,
    mth,
    total_sales,
    LAG(total_sales) OVER (ORDER BY yr, mth) AS prev_month_sales,
    ROUND(
        (total_sales - LAG(total_sales) OVER (ORDER BY yr, mth)) * 100.0
        / NULLIF(LAG(total_sales) OVER (ORDER BY yr, mth), 0), 2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY yr, mth;

-- Q8. Impact of discount on profit
SELECT
    CASE
        WHEN Discount = 0               THEN 'No Discount'
        WHEN Discount <= 0.20           THEN 'Low (up to 20%)'
        WHEN Discount <= 0.40           THEN 'Medium (21-40%)'
        ELSE                                 'High (above 40%)'
    END AS discount_band,
    COUNT(*)       AS total_rows,
    SUM(Sales)     AS total_sales,
    SUM(Profit)    AS total_profit
FROM Superstore_clean
GROUP BY
    CASE
        WHEN Discount = 0               THEN 'No Discount'
        WHEN Discount <= 0.20           THEN 'Low (up to 20%)'
        WHEN Discount <= 0.40           THEN 'Medium (21-40%)'
        ELSE                                 'High (above 40%)'
    END
ORDER BY total_profit DESC;

-- Q9. Repeat purchase rate (CTE)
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

-- Q10. Top 5 customers by total sales
SELECT TOP 5
    Customer_ID,
    Customer_Name,
    SUM(Sales)  AS total_spent,
    SUM(Profit) AS total_profit
FROM Superstore_clean
GROUP BY Customer_ID, Customer_Name
ORDER BY total_spent DESC;

SELECT Sub_Category, SUM(Sales) AS sales, SUM(Profit) AS profit,
       ROUND(AVG(Discount), 2) AS avg_discount
FROM Superstore_clean
WHERE Customer_ID = 'SM-20320'
GROUP BY Sub_Category
ORDER BY profit;

/* ============================================================
   VIEW FOR POWER BI
   ============================================================ */
GO
CREATE OR ALTER VIEW monthly_sales_summary AS
SELECT
    YEAR(Order_Date)  AS yr,
    MONTH(Order_Date) AS mth,
    Region,
    Category,
    SUM(Sales)        AS total_sales,
    SUM(Profit)       AS total_profit,
    COUNT(DISTINCT Order_ID) AS total_orders
FROM Superstore_clean
GROUP BY YEAR(Order_Date), MONTH(Order_Date), Region, Category;
GO

SELECT TOP 10 * FROM monthly_sales_summary;
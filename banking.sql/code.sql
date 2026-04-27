CREATE TABLE Branches (
    Branch_ID     INT           PRIMARY KEY,
    City          VARCHAR(100)  NOT NULL,
    Region        VARCHAR(50)   NOT NULL,
    Firm_Revenue  DECIMAL(18,2) NOT NULL,
    Expenses      DECIMAL(18,2) NOT NULL,
    Profit_Margin DECIMAL(5,2)  NOT NULL
);
CREATE TABLE Customers (
    Customer_ID   INT          PRIMARY KEY,
    Age           DECIMAL(5,1) NULL,
    Customer_Type VARCHAR(50)  NULL,
    City          VARCHAR(100) NULL,
    Region        VARCHAR(50)  NOT NULL,
    Bank_Name     VARCHAR(100) NOT NULL,
    Branch_ID     INT          NOT NULL,
    CONSTRAINT FK_Customers_Branch
        FOREIGN KEY (Branch_ID) REFERENCES Branches(Branch_ID)
		
);


CREATE TABLE Transactions (
    Transaction_ID     INT           PRIMARY KEY,
    Customer_ID        INT           NOT NULL,
    Account_Type       VARCHAR(50)   NOT NULL,
    Total_Balance      DECIMAL(18,2) NOT NULL,
    Transaction_Amount DECIMAL(18,2) NOT NULL,
    Investment_Amount  DECIMAL(18,2) NOT NULL,
    Investment_Type    VARCHAR(100)  NOT NULL,
    Transaction_Date   DATE          NOT NULL,
    CONSTRAINT FK_Transactions_Customer
        FOREIGN KEY (Customer_ID) REFERENCES Customers(Customer_ID)
);


SELECT * FROM public. branches;
SELECT COUNT(*) FROM branches;


SELECT table_name 
FROM information_schema.tables
WHERE table_schema = 'public';



-- امسح الجداول بالترتيب الصح
TRUNCATE TABLE transactions CASCADE;
TRUNCATE TABLE customers CASCADE;
TRUNCATE TABLE branches CASCADE;


SELECT COUNT(*) FROM branches; -- 




-- شيل الـ Foreign Keys الأول
ALTER TABLE customers    DROP CONSTRAINT IF EXISTS fk_customers_branch;
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS fk_transactions_customer;

-- استورد branches
COPY public.branches(branch_id, city, region, firm_revenue, expenses, profit_margin)
FROM 'E:/Banking_Project/bank_data.csv'
DELIMITER ','
CSV HEADER;

-- تحقق
SELECT COUNT(*) FROM branches;

-- اسمح بـ NULL في firm_revenue
ALTER TABLE branches 
ALTER COLUMN firm_revenue DROP NOT NULL;

-- دلوقتي استورد
COPY public.branches(branch_id, city, region, firm_revenue, expenses, profit_margin)
FROM 'E:/Banking_Project/bank_data.csv'
DELIMITER ','
CSV HEADER;

-- تحقق
SELECT city FROM branches;	
-- استورد customers
COPY public.customers(customer_id, age, customer_type, city, region, bank_name, branch_id)
FROM 'E:/Banking_Project/customer_data.csv'
DELIMITER ','
CSV HEADER;

-- تحقق
SELECT COUNT(*) FROM customers;
-- استورد transactions
COPY public.transactions(transaction_id, customer_id, account_type, total_balance, transaction_amount, investment_amount, investment_type, transaction_date)
FROM 'E:/Banking_Project/transaction_data.csv'
DELIMITER ','
CSV HEADER;

-- تحقق
SELECT COUNT(*) FROM transactions;

SELECT 'branches'    AS table_name, COUNT(*) AS total FROM branches
UNION ALL
SELECT 'customers',                 COUNT(*)           FROM customers
UNION ALL
SELECT 'transactions',              COUNT(*)           FROM transactions;

SELECT
    SUM(CASE WHEN Age           IS NULL THEN 1 ELSE 0 END) AS Null_Age,
    SUM(CASE WHEN Customer_Type IS NULL THEN 1 ELSE 0 END) AS Null_CustomerType,
    SUM(CASE WHEN City          IS NULL THEN 1 ELSE 0 END) AS Null_City
FROM Customers;

UPDATE Customers
SET Customer_Type = 'Unknown'
WHERE Customer_Type IS NULL;

UPDATE Customers
SET City = 'Unknown'
WHERE City IS NULL;

-- تحديث الـ Age الـ NULL بالمتوسط
UPDATE Customers
SET Age = (SELECT AVG(Age) FROM Customers WHERE Age IS NOT NULL)
WHERE Age IS NULL;


SELECT
    Customer_Type,
    COUNT(*)                                  AS Total_Customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS Percentage
FROM Customers
GROUP BY Customer_Type
ORDER BY Total_Customers DESC;

-- 4.2 إجمالي المعاملات لكل نوع حساب
SELECT
    Account_Type,
    COUNT(*)                   AS Total_Transactions,
    SUM(Transaction_Amount)    AS Total_Amount,
    AVG(Transaction_Amount)    AS Avg_Amount,
    MAX(Transaction_Amount)    AS Max_Amount,
    MIN(Transaction_Amount)    AS Min_Amount
FROM Transactions
GROUP BY Account_Type
ORDER BY Total_Amount DESC;

-- 4.3 أداء الفروع حسب المنطقة
SELECT
    Region,
    COUNT(*)            AS Total_Branches,
    SUM(Firm_Revenue)   AS Total_Revenue,
    SUM(Expenses)       AS Total_Expenses,
    AVG(Profit_Margin)  AS Avg_Profit_Margin
FROM Branches
GROUP BY Region
ORDER BY Total_Revenue DESC;

-- 4.4 توزيع الاستثمارات
SELECT
    Investment_Type,
    COUNT(*)                   AS Total_Investments,
    SUM(Investment_Amount)     AS Total_Invested,
    AVG(Investment_Amount)     AS Avg_Investment
FROM Transactions
GROUP BY Investment_Type
ORDER BY Total_Invested DESC;


-- 5.1 Monthly Transaction Trend (MoM Growth)
-- -------------------------------------------------------
WITH Monthly_Sales AS (
    SELECT
        to_char(Transaction_Date, 'yyyy-MM')     AS Month,
        COUNT(*)                                AS Total_Transactions,
        SUM(Transaction_Amount)                 AS Total_Amount
    FROM Transactions
    GROUP BY to_char(Transaction_Date, 'yyyy-MM')
),
Monthly_With_Growth AS (
    SELECT
        Month,
        Total_Transactions,
        Total_Amount,
        LAG(Total_Amount) OVER (ORDER BY Month) AS Prev_Month_Amount,
        ROUND(
            (Total_Amount - LAG(Total_Amount) OVER (ORDER BY Month))
            / NULLIF(LAG(Total_Amount) OVER (ORDER BY Month), 0) * 100
        , 2) AS MoM_Growth_Pct
    FROM Monthly_Sales
)
SELECT * FROM Monthly_With_Growth
ORDER BY Month;

SELECT
    Customer_ID,
    Transaction_Date,
    Transaction_Amount,
    SUM(Transaction_Amount) OVER (
        PARTITION BY Customer_ID
        ORDER BY Transaction_Date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS Running_Total
FROM Transactions
ORDER BY Customer_ID, Transaction_Date;

WITH Customer_Summary AS (
    SELECT
        t.Customer_ID,
        c.Customer_Type,
        c.Region,
        COUNT(t.Transaction_ID)  AS Total_Transactions,
        SUM(t.Transaction_Amount) AS Total_Amount,
        AVG(t.Total_Balance)      AS Avg_Balance
    FROM Transactions t
    JOIN Customers c ON t.Customer_ID = c.Customer_ID
    GROUP BY t.Customer_ID, c.Customer_Type, c.Region
)
SELECT
    Customer_ID,
    Customer_Type,
    Region,
    Total_Transactions,
    Total_Amount,
    Avg_Balance,
    RANK() OVER (ORDER BY Total_Amount DESC)                        AS Overall_Rank,
    RANK() OVER (PARTITION BY Region ORDER BY Total_Amount DESC)    AS Region_Rank
FROM Customer_Summary
ORDER BY Overall_Rank;
















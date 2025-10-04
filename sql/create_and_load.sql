
--CREATION OF TABLES IN STAR SCHEMA START

-- Product Dimension Table with common product details
CREATE TABLE Product (
    ProductID NUMBER PRIMARY KEY,
    ProductName VARCHAR2(255),
    Category VARCHAR2(50) CHECK (Category IN ('Alcoholic', 'Non-alcoholic')),
    ProductSize NUMBER
);

-- Customer Dimension Table with common customer details
CREATE TABLE Customer (
    CustomerID NUMBER PRIMARY KEY,
    FirstName VARCHAR2(100),
    LastName VARCHAR2(100),
    Street VARCHAR2(255),
    StNumber VARCHAR2(10),
    ZIP VARCHAR2(10),
    City VARCHAR2(100),
    Gender VARCHAR2(10),
    DateOfBirth DATE,
    CONSTRAINT chk_gender CHECK (Gender IN ('Male', 'Female', 'Other'))
);

-- Branch Dimension Table
CREATE TABLE Branch (
    BranchID NUMBER PRIMARY KEY,
    BranchName VARCHAR2(100),
    Region VARCHAR2(10) CHECK (Region IN ('east', 'west', 'north'))
);


-- Time Dimension Table
CREATE TABLE Time (
    TimeID NUMBER PRIMARY KEY,
    Day DATE,
    Week NUMBER,
    Month NUMBER,
    Quarter NUMBER,
    Year NUMBER
);

-- Sales Fact Table with Composite Primary Key
CREATE TABLE Sales (
    ProductID NUMBER,
    CustomerID NUMBER,
    BranchID NUMBER,
    TimeID NUMBER,
    Quantity NUMBER,
    PRIMARY KEY (ProductID, CustomerID, BranchID, TimeID),
    FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    FOREIGN KEY (ProductID) REFERENCES Product(ProductID),
    FOREIGN KEY (branchID) REFERENCES Branch(BranchID),
    FOREIGN KEY (TimeID) REFERENCES Time(TimeID)
);

--CREATION OF TABLES IN STAR SCHEMA END
--END OF PRACTICAL TASK2







--PART 1. Read customers, normalize their attributes and clean them.
-- Temporary table to hold data from all branches
CREATE GLOBAL TEMPORARY TABLE temp_all_customers (
    CustomerID NUMBER,
    FirstName VARCHAR2(100),
    LastName VARCHAR2(100),
    Street VARCHAR2(255),
    StNumber VARCHAR2(10),
    ZIP VARCHAR2(10),
    City VARCHAR2(100),
    Gender VARCHAR2(10),
    DateOfBirth DATE
) ON COMMIT PRESERVE ROWS;


--Insert Data from Each Branch into the Temporary Table:
-- Branch 2 Customer Data
INSERT INTO temp_all_customers (CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth)
SELECT 
    NUM,
    FIRSTNAME,
    LASTNAME,
    '' AS Street,
    '' AS StNumber,
    '' AS ZIP,
    '' AS City,
    '' AS Gender,
    BDAY AS DateOfBirth
FROM BRANCH2_CUSTOMER;


-- Branch 4 Customer Data
INSERT INTO temp_all_customers (CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth)
SELECT 
    CUSTUMERNUMBER,
    FIRSTNAME,
    NAME,
    SUBSTR(STREET_NO, 1, LENGTH(STREET_NO) - INSTR(REVERSE(STREET_NO), ' ')) AS Street,
    SUBSTR(STREET_NO, -INSTR(REVERSE(STREET_NO), ' ') + 1) AS StNumber,
    ZIP,
    PLACE,
    CASE WHEN UPPER(GENDER) = 'W' THEN 'Female' ELSE 'Male' END AS Gender,
    BDAY AS DateOfBirth
FROM BRANCH4_CUSTOMER;


-- Branch 5 Customer Data
INSERT INTO temp_all_customers (CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth)
SELECT 
    ID,
    SURNAME,
    NAME,
    STR,
    NO,
    ZIP,
    '' AS City,
    CASE WHEN UPPER(GEND) = 'W' THEN 'Female' ELSE 'Male' END AS Gender,
    BDAY AS DateOfBirth
FROM BRANCH5_CUSTOMER;


--PART 2. Deduplicate and Insert into Customer Table, i. e. when a customer is registered in multiple branches and would thus be multiple times in your database, if you simply copied the data. 
--Create a temporary table with a completeness score
CREATE GLOBAL TEMPORARY TABLE temp_customers (
    CustomerID NUMBER,
    FirstName VARCHAR2(100),
    LastName VARCHAR2(100),
    Street VARCHAR2(255),
    StNumber VARCHAR2(10),
    ZIP VARCHAR2(10),
    City VARCHAR2(100),
    Gender VARCHAR2(10),
    DateOfBirth DATE,
    rn NUMBER
) ON COMMIT PRESERVE ROWS;

-- Insert data into the temporary table
INSERT INTO temp_customers (CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth, rn)
SELECT 
    CustomerID,
    FirstName,
    LastName,
    Street,
    StNumber,
    ZIP,
    City,
    Gender,
    DateOfBirth,
    (CASE WHEN FirstName IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN LastName IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN Street IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN StNumber IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN ZIP IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN City IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN Gender IS NOT NULL THEN 1 ELSE 0 END) +
    (CASE WHEN DateOfBirth IS NOT NULL THEN 1 ELSE 0 END) AS rn
FROM temp_all_customers;



-- Insert the most complete unique customers into the Customer table
INSERT INTO Customer (CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth)
SELECT 
    CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth
FROM (
    SELECT 
        CustomerID, FirstName, LastName, Street, StNumber, ZIP, City, Gender, DateOfBirth,
        ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY rn DESC) as rnk
    FROM temp_customers
)
WHERE rnk = 1;


COMMIT;


--PART 6: Determine the Age Groups of Customers
CREATE OR REPLACE VIEW CustomerAgeGroup AS
SELECT
    CustomerID,
    FirstName,
    LastName,
    Street,
    StNumber,
    ZIP,
    City,
    Gender,
    DateOfBirth,
    CASE
        WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, DateOfBirth) / 12) BETWEEN 0 AND 15 THEN 'child'
        WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, DateOfBirth) / 12) BETWEEN 16 AND 19 THEN 'youngster'
        WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, DateOfBirth) / 12) BETWEEN 20 AND 29 THEN 'young adult'
        WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, DateOfBirth) / 12) BETWEEN 30 AND 49 THEN 'adult'
        WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, DateOfBirth) / 12) >= 50 THEN 'old adult'
    END AS AgeGroup
FROM
    Customer;
   
--Run this to see CustomerAgeGroups
SELECT * FROM CustomerAgeGroup;



--PART 3. READ PRODUCTS, NORMALIZE AND CLEAN THEIR ATTRIBUTES.
--CREATE A TEMPORARY TABLE FOR INSERTING ALL PRODUCTS AND DOING NORMALIZATION:
CREATE GLOBAL TEMPORARY TABLE temp_all_products (
    ProductID NUMBER,
    ProductName VARCHAR2(255),
    Category VARCHAR2(50),
    ProductSize NUMBER,
    BranchID NUMBER
) ON COMMIT PRESERVE ROWS;
 

-- Branch 2 Product Data
INSERT INTO temp_all_products (ProductID, ProductName, Category, ProductSize, BranchID)
SELECT 
    NUM,
    LABEL,
    CASE 
        WHEN TYPE = 'Alkoholfrei' THEN 'Non-alcoholic'
        ELSE 'Alcoholic'
    END AS Category,
    LITER,
    2 AS BranchID -- Branch 2 ID
FROM BRANCH2_PRODUCT;

-- Branch 4 Product Data with category mapping
INSERT INTO temp_all_products (ProductID, ProductName, Category, ProductSize, BranchID)
SELECT 
    PRODUCTNUMBER,
    NAME,
    CASE 
        WHEN SID = 1 THEN 'Non-alcoholic'
        WHEN SID = 2 THEN 'Alcoholic'
        ELSE 'Unknown'
    END AS Category,
    CASE 
        -- Adjusting regular expression to handle leading commas
        WHEN REGEXP_LIKE("SIZE", '^[+-]?\d*(,\d+)?$') THEN TO_NUMBER(REPLACE("SIZE", ',', '.'))
        ELSE NULL  -- Handle invalid numbers by setting them to NULL
    END AS ProductSize,
    4 AS BranchID -- Branch 4 ID
FROM BRANCH4_PRODUCT;


-- Branch 5 Product Data
INSERT INTO temp_all_products (ProductID, ProductName, Category, ProductSize, BranchID)
SELECT 
    ID,
    NAME,
    CASE 
        WHEN SORT = 'Alkoholfrei' THEN 'Non-alcoholic'
        ELSE 'Alcoholic'
    END AS Category,
    SZ,
    5 AS BranchID -- Branch 5 ID
FROM BRANCH5_PRODUCT;


-- Create a temporary table for deduplicated products
CREATE GLOBAL TEMPORARY TABLE temp_dedup_products (
    ProductID NUMBER,
    ProductName VARCHAR2(255),
    Category VARCHAR2(50),
    ProductSize NUMBER
) ON COMMIT PRESERVE ROWS;

-- Insert unique products into the temporary deduplication table
INSERT INTO temp_dedup_products (ProductID, ProductName, Category, ProductSize)
SELECT DISTINCT ProductID, ProductName, Category, ProductSize
FROM temp_all_products;


-- Insert unique products into the Product table
INSERT INTO Product (ProductID, ProductName, Category, ProductSize)
SELECT ProductID, ProductName, Category, ProductSize
FROM temp_dedup_products;



--OTHER TABLES WHICH WE NEED TO INSERT DATA IN THEM
-- Insert branch data into the Branch table
INSERT INTO Branch (BranchID, BranchName, Region)
SELECT 2, 'Branch 2', 'west' FROM DUAL
UNION ALL
SELECT 4, 'Branch 4', 'north' FROM DUAL
UNION ALL
SELECT 5, 'Branch 5', 'east' FROM DUAL



-- Insert relevant dates into the Time table
-- Create a temporary table to hold unique dates from sales data
CREATE GLOBAL TEMPORARY TABLE temp_dates (
    Day DATE
) ON COMMIT PRESERVE ROWS;

-- Extract dates from Branch 2 Buys
INSERT INTO temp_dates (Day)
SELECT DISTINCT "DATE"
FROM BRANCH2_BUYS;

-- Extract dates from Branch 4 Orders
INSERT INTO temp_dates (Day)
SELECT DISTINCT "DATE"
FROM BRANCH4_ORDER;

-- Extract dates from Branch 5 Orders
INSERT INTO temp_dates (Day)
SELECT DISTINCT "DATE"
FROM BRANCH5_ORDER;


-- Insert unique dates into the Time table with calculated week, month, quarter, and year
INSERT INTO Time (TimeID, Day, Week, Month, Quarter, Year)
SELECT 
    ROWNUM AS TimeID, 
    Day,
    TO_NUMBER(TO_CHAR(Day, 'IW')) AS Week,
    TO_NUMBER(TO_CHAR(Day, 'MM')) AS Month,
    TO_NUMBER(TO_CHAR(Day, 'Q')) AS Quarter,
    TO_NUMBER(TO_CHAR(Day, 'YYYY')) AS Year
FROM (
    SELECT DISTINCT Day 
    FROM temp_dates
)
ORDER BY Day;




--PART4,5:CALCULATE THE TRUNOVER (SALES VOLUME)
--Insert Sales Data from Each Branch
-- Branch 2 Sales Data
INSERT INTO Sales (CustomerID, ProductID, BranchID, TimeID, Quantity)
SELECT 
    CNUMBER AS CustomerID,
    PNUMBER AS ProductID,
    2 AS BranchID, -- Branch 2 ID
    (SELECT TIMEID FROM TIME t WHERE t.DAY = BRANCH2_BUYS."DATE") AS TIMEID, 
    CASE 
        WHEN AMOUNT = 'two' THEN 2 
        WHEN AMOUNT = 'three' THEN 3 
        WHEN AMOUNT = 'four' THEN 4 
        ELSE NULL  
    END AS Quantity
FROM BRANCH2_BUYS;

-- Branch 4 Sales Data
INSERT INTO Sales (CustomerID, ProductID, BranchID, TimeID, Quantity)
SELECT 
    o.CID AS CustomerID,
    i.PID AS ProductID,
    4 AS BranchID, -- Branch 4 ID
    (SELECT TimeID FROM time t WHERE t.DAY = o."DATE")AS TIMEID,
    i.AMOUNT AS Quantity
FROM BRANCH4_ITEM i
JOIN BRANCH4_ORDER o ON i.OID = o.ORDERID;

-- Branch 5 Sales Data
INSERT INTO Sales (CustomerID, ProductID, BranchID, TimeID, Quantity)
SELECT 
    o.CUSTOMER AS CustomerID,
    s.PRODUCT AS ProductID,
    5 AS BranchID, -- Branch 5 ID
    (SELECT TIMEID FROM TIME t WHERE t.DAY = o."DATE" ) AS TIMEID,
    s.AMOUNT AS Quantity
FROM BRANCH5_ORDERS s
JOIN BRANCH5_ORDER o ON s."ORDER" = o.OID;


-- Create a view to calculate turnover by joining with branch product tables to get the price
CREATE OR REPLACE VIEW Turnover AS
SELECT 
    s.CustomerID,
    s.ProductID,
    s.BranchID,
    s.TIMEID,
    s.Quantity,
    COALESCE(
        CASE s.BranchID
            WHEN 2 THEN (SELECT TO_NUMBER(REPLACE(p.PRICE, ',', '.')) FROM BRANCH2_PRODUCT p WHERE p.NUM = s.ProductID)
            WHEN 4 THEN (SELECT TO_NUMBER(p.PRICE) FROM BRANCH4_PRODUCT p WHERE p.PRODUCTNUMBER = s.ProductID)
            WHEN 5 THEN (SELECT TO_NUMBER(p.PRICE) FROM BRANCH5_PRODUCT p WHERE p.ID = s.ProductID)
        END, 0
    ) AS Price,
    s.Quantity * COALESCE(
        CASE s.BranchID
            WHEN 2 THEN (SELECT TO_NUMBER(REPLACE(p.PRICE, ',', '.')) FROM BRANCH2_PRODUCT p WHERE p.NUM = s.ProductID)
            WHEN 4 THEN (SELECT TO_NUMBER(p.PRICE) FROM BRANCH4_PRODUCT p WHERE p.PRODUCTNUMBER = s.ProductID)
            WHEN 5 THEN (SELECT TO_NUMBER(p.PRICE) FROM BRANCH5_PRODUCT p WHERE p.ID = s.ProductID)
        END, 0
    ) AS TotalTurnover
FROM Sales s;

SELECT * FROM Turnover

-- Create a view to calculate sales volume in liters
CREATE OR REPLACE VIEW SalesVolume AS
SELECT 
    s.CustomerID,
    SUM(s.Quantity * p.ProductSize) AS TotalVolumeInLiters
FROM Sales s
JOIN Product p ON s.ProductID = p.ProductID
GROUP BY s.CustomerID;

SELECT * FROM SalesVolume


   
--DROP ALL TEMPORARY TABLES
DROP TABLE TEMP_DATES;
DROP TABLE temp_all_customers;
DROP TABLE temp_customers;
DROP TABLE temp_all_products;
DROP TABLE temp_dedup_products;








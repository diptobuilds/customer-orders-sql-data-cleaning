CREATE DATABASE dirty_data_project;
USE dirty_data_project;
show tables;
select * from dirty_customer_orders_raw limit 10 ;
SELECT COUNT(*) AS total_rows FROM dirty_customer_orders_raw;
rename table dirty_customer_orders_raw to customer_orders_raw ;
SELECT *FROM customer_orders_raw LIMIT 10;
DESCRIBE customer_orders_raw;
SELECT COUNT(*) AS total_rows FROM customer_orders_raw;
SELECT *FROM customer_orders_raw LIMIT 10;
ALTER TABLE customer_orders_raw RENAME COLUMN `ï»¿CustomerID` TO CustomerID;
-- Checking for NULL values
SELECT
    COUNT(*) AS total_rows,
    SUM(CustomerID IS NULL) AS missing_customer_id,
    SUM(Name IS NULL) AS missing_name,
    SUM(Email IS NULL) AS missing_email,
    SUM(Phone IS NULL) AS missing_phone,
    SUM(Country IS NULL) AS missing_country,
    SUM(SignupDate IS NULL) AS missing_signup_date,
    SUM(Category IS NULL) AS missing_category,
    SUM(OrderAmount IS NULL) AS missing_order_amount
FROM customer_orders_raw;
-- Checking for blank values
SELECT
    SUM(TRIM(Name) = '') AS blank_names,
    SUM(TRIM(Email) = '') AS blank_emails,
    SUM(TRIM(Phone) = '') AS blank_phones,
    SUM(TRIM(Country) = '') AS blank_countries,
    SUM(TRIM(SignupDate) = '') AS blank_signup_dates,
    SUM(TRIM(Category) = '') AS blank_categories,
    SUM(TRIM(OrderAmount) = '') AS blank_order_amounts
FROM customer_orders_raw;
-- Checking for duplicate Customer ID
SELECT
    CustomerID,
    COUNT(*) AS occurrences
FROM customer_orders_raw
GROUP BY CustomerID
HAVING COUNT(*) > 1;
-- Inspecting the repeated records
SELECT * 
FROM customer_orders_raw
WHERE CustomerID IN (
    SELECT CustomerID
    FROM customer_orders_raw
    GROUP BY CustomerID
    HAVING COUNT(*) > 1
)
ORDER BY CustomerID;
-- Confirming the exact duplicate rows
SELECT
    CustomerID
    Name,
    Email,
    Phone,
    Country,
    SignupDate,
    Category,
    OrderAmount,
    COUNT(*) AS occurrences
FROM customer_orders_raw
GROUP BY
    CustomerID,
    Name,
    Email,
    Phone,
    Country,
    SignupDate,
    Category,
    OrderAmount
HAVING COUNT(*) > 1
ORDER BY CustomerID;
-- creating a seperate working table
CREATE TABLE customer_orders_clean AS
SELECT *
FROM customer_orders_raw;
SELECT COUNT(*) AS total_rows FROM customer_orders_clean;
select * from customer_orders_clean;
-- creating temporary table of unique records
CREATE TEMPORARY TABLE customer_orders_deduplicated AS
SELECT DISTINCT *
FROM customer_orders_clean;

SELECT COUNT(*) AS deduplicated_rows FROM customer_orders_deduplicated;
-- replace contents of working table with those from duplicated table
DELETE FROM customer_orders_clean;
INSERT INTO customer_orders_clean
SELECT *
FROM customer_orders_deduplicated;

SELECT COUNT(*) AS total_rows
FROM customer_orders_clean;
-- reomoving the verified duplicate rows
CREATE TEMPORARY TABLE customer_orders_deduplicated AS
SELECT DISTINCT *
FROM customer_orders_clean;
select * from customer_orders_deduplicated;
SELECT COUNT(*) AS deduplicated_rows FROM customer_orders_deduplicated;
-- updateing customer_orders_clean
DELETE FROM customer_orders_clean;

INSERT INTO customer_orders_clean
SELECT *
FROM customer_orders_deduplicated;

SELECT COUNT(*) AS total_rows
FROM customer_orders_clean;
-- investigate the blank values
SELECT *
FROM customer_orders_clean
WHERE TRIM(Email) = ''
   OR TRIM(Phone) = ''
   OR TRIM(OrderAmount) = '';
-- Measuring missing values accurately
SELECT
    COUNT(*) AS total_rows,

    SUM(TRIM(Email) = '') AS blank_emails,

    SUM(TRIM(Phone) = '') AS blank_phones,

    SUM(
        TRIM(OrderAmount) = ''
        OR UPPER(TRIM(OrderAmount)) = 'N/A'
    ) AS missing_order_amounts

FROM customer_orders_clean;
-- Checking order amount formats
SELECT
    OrderAmount,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY OrderAmount
ORDER BY occurrences DESC, OrderAmount
LIMIT 40;
-- creating a numeric version of order amount
ALTER TABLE customer_orders_clean
ADD COLUMN OrderAmount_Clean DECIMAL(12,2);

UPDATE customer_orders_clean
SET OrderAmount_Clean =
    CASE
        WHEN OrderAmount IS NULL
          OR TRIM(OrderAmount) = ''
          OR UPPER(TRIM(OrderAmount)) = 'N/A'
        THEN NULL

        WHEN TRIM(OrderAmount) REGEXP '^\\(.*\\)$'
        THEN -CAST(
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(TRIM(OrderAmount), '(', ''),
                    ')', ''),
                ',', ''),
            '$', '') AS DECIMAL(12,2)
        )

        ELSE CAST(
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(TRIM(OrderAmount), '$', ''),
                    ',', ''),
                ' USD', ''),
            ' usd', '') AS DECIMAL(12,2)
        )
    END;
    
SELECT
    OrderAmount,
    OrderAmount_Clean
FROM customer_orders_clean
LIMIT 40;
-- validate the amount conversion
SELECT
    OrderAmount,
    OrderAmount_Clean
FROM customer_orders_clean
WHERE
    (
        TRIM(OrderAmount) <> ''
        AND UPPER(TRIM(OrderAmount)) <> 'N/A'
        AND OrderAmount_Clean IS NULL
    )
    OR OrderAmount IS NULL;
-- checking the cleaned numeric column
SELECT
    COUNT(*) AS total_rows,
    COUNT(OrderAmount_Clean) AS numeric_amounts,
    SUM(OrderAmount_Clean IS NULL) AS missing_amounts,
    MIN(OrderAmount_Clean) AS minimum_amount,
    MAX(OrderAmount_Clean) AS maximum_amount
FROM customer_orders_clean;
-- Check and correct date format
SELECT
    SignupDate,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY SignupDate
ORDER BY SignupDate
LIMIT 40;
-- Create a clean data column
ALTER TABLE customer_orders_clean
ADD COLUMN SignupDate_Clean DATE;

SELECT SignupDate
FROM customer_orders_clean
WHERE SignupDate REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{2}$'
ORDER BY SignupDate;
-- Convert the dates into SignupDate_Clean
UPDATE customer_orders_clean
SET SignupDate_Clean =
    CASE
        -- YYYY-MM-DD
        WHEN SignupDate REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
        THEN STR_TO_DATE(SignupDate, '%Y-%m-%d')

        -- MM-DD-YY
        WHEN SignupDate REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{2}$'
        THEN STR_TO_DATE(SignupDate, '%m-%d-%y')

        -- MM/DD/YYYY
        WHEN SignupDate REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
        THEN STR_TO_DATE(SignupDate, '%m/%d/%Y')

        -- DD-Mon-YYYY
        WHEN SignupDate REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$'
        THEN STR_TO_DATE(SignupDate, '%d-%b-%Y')

        -- Mon DD, YYYY
        WHEN SignupDate REGEXP '^[A-Za-z]+ [0-9]{1,2}, [0-9]{4}$'
        THEN STR_TO_DATE(SignupDate, '%M %d, %Y')

        ELSE NULL
    END;
-- Check which dates didn't convert
SELECT SignupDate
FROM customer_orders_clean
WHERE SignupDate_Clean IS NULL
  AND SignupDate IS NOT NULL
  AND TRIM(SignupDate) <> '';
  
SELECT
    SignupDate,
    SignupDate_Clean
FROM customer_orders_clean
LIMIT 40;
-- verify date conversion
SELECT
    COUNT(*) AS total_rows,
    COUNT(SignupDate_Clean) AS converted_dates,
    SUM(SignupDate_Clean IS NULL) AS missing_clean_dates
FROM customer_orders_clean;
-- Inspect the category values
 SELECT
    Category,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY Category
ORDER BY Category;
-- Create a clean category column
ALTER TABLE customer_orders_clean
ADD COLUMN Category_Clean VARCHAR(50);

UPDATE customer_orders_clean
SET Category_Clean =
    CASE
        WHEN LOWER(TRIM(Category)) IN ('book', 'books')
            THEN 'Books'

        WHEN LOWER(TRIM(Category)) IN ('clothing', 'cloths')
            THEN 'Clothing'

        WHEN LOWER(TRIM(Category)) IN ('electronic', 'electronics')
            THEN 'Electronics'

        WHEN REPLACE(LOWER(TRIM(Category)), ' ', '') = 'home&garden'
            THEN 'Home & Garden'

        WHEN LOWER(TRIM(Category)) IN ('sport', 'sports')
            THEN 'Sports'

        WHEN LOWER(TRIM(Category)) IN ('toy', 'toys')
            THEN 'Toys'

        WHEN LOWER(TRIM(Category)) = 'apparel'
            THEN 'Apparel'

        ELSE TRIM(Category)
    END;
    
-- Verify the results
SELECT
    Category_Clean,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY Category_Clean
ORDER BY Category_Clean;
-- Inspect the country names
SELECT
    Country,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY Country
ORDER BY Country;
-- Inspecting CA records ( because CA can mean Canada or California)
SELECT *
FROM customer_orders_clean
WHERE UPPER(TRIM(Country)) = 'CA';
-- Create the standardized country column
ALTER TABLE customer_orders_clean
ADD COLUMN Country_Clean VARCHAR(50);

UPDATE customer_orders_clean
SET Country_Clean =
    CASE
        WHEN UPPER(TRIM(Country)) IN ('AUS', 'AUSTRALIA')
            THEN 'Australia'

        WHEN UPPER(TRIM(Country)) IN
             ('BRITAIN', 'U.K.', 'UK', 'UNITED KINGDOM', 'ENGLAND')
            THEN 'United Kingdom'

        WHEN UPPER(TRIM(Country)) = 'CANADA'
            THEN 'Canada'

        WHEN UPPER(TRIM(Country)) IN ('DE', 'GERMANY')
            THEN 'Germany'

        WHEN UPPER(TRIM(Country)) IN
             ('KSA', 'S. ARABIA', 'SAUDI ARABIA')
            THEN 'Saudi Arabia'

        WHEN UPPER(TRIM(Country)) IN
             ('U.S.A.', 'US', 'USA', 'UNITED STATES')
            THEN 'United States'

        ELSE TRIM(Country)
    END;

-- Mapping CA to Canada ( CA is in Country column along with other similar names)
UPDATE customer_orders_clean
SET Country_Clean = 'Canada'
WHERE UPPER(TRIM(Country)) = 'CA';
-- Verify the results
SELECT
    Country_Clean,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY Country_Clean
ORDER BY Country_Clean;
-- Fix and Standardise Names
ALTER TABLE customer_orders_clean
ADD COLUMN Name_Clean VARCHAR(100);

UPDATE customer_orders_clean
SET Name_Clean = CONCAT(
    UPPER(LEFT(TRIM(Name), 1)),
    LOWER(SUBSTRING(TRIM(Name), 2))
);

UPDATE customer_orders_clean
SET Name_Clean = TRIM(
    REGEXP_REPLACE(Name, '[[:space:]]+', ' ')
); -- to fix incosistent spacing

UPDATE customer_orders_clean
SET Name_Clean = CONCAT(
    UPPER(LEFT(TRIM(Name), 1)),
    LOWER(SUBSTRING(TRIM(Name), 2))
);

SELECT
    Name,
    Name_Clean
FROM customer_orders_clean
LIMIT 30;

UPDATE customer_orders_clean
SET Name_Clean = CONCAT(
    UPPER(LEFT(TRIM(REGEXP_REPLACE(Name, '[[:space:]]+', ' ')), 1)),
    LOWER(
        SUBSTRING(
            TRIM(REGEXP_REPLACE(Name, '[[:space:]]+', ' ')),
            2
        )
    )
);

SELECT Name, Name_Clean
FROM customer_orders_clean
LIMIT 30;

-- Standardize and validate email addresses
ALTER TABLE customer_orders_clean
ADD COLUMN Email_Clean VARCHAR(255);

UPDATE customer_orders_clean
SET Email_Clean =
    CASE
        WHEN Email IS NULL OR TRIM(Email) = ''
            THEN NULL
        ELSE LOWER(TRIM(Email))
    END;

SELECT
    Email,
    Email_Clean
FROM customer_orders_clean
LIMIT 30;

SELECT
    COUNT(*) AS total_rows,
    SUM(Email_Clean IS NULL) AS missing_emails,
    SUM(
        Email_Clean IS NOT NULL
        AND Email_Clean NOT LIKE '%_@_%._%'
    ) AS suspicious_emails
FROM customer_orders_clean;
-- Clean, fix and standardise phone numbers
ALTER TABLE customer_orders_clean
ADD COLUMN Phone_Clean VARCHAR(30);

UPDATE customer_orders_clean
SET Phone_Clean =
    CASE
        WHEN Phone IS NULL OR TRIM(Phone) = ''
            THEN NULL
        ELSE REGEXP_REPLACE(TRIM(Phone), '[^0-9]', '')
    END;
    
SELECT
    Phone,
    Phone_Clean
FROM customer_orders_clean
LIMIT 30;

SELECT
    COUNT(*) AS total_rows,
    SUM(Phone_Clean IS NULL) AS missing_phones,
    SUM(
        Phone_Clean IS NOT NULL
        AND LENGTH(Phone_Clean) < 10
    ) AS fewer_than_10_digits,
    SUM(
        Phone_Clean IS NOT NULL
        AND LENGTH(Phone_Clean) > 15
    ) AS more_than_15_digits
FROM customer_orders_clean;  -- Checking phone completeness and number lengths

-- Checking for duplicate customer records
SELECT
    CustomerID,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY CustomerID
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- Check for duplicate rows across the cleaned columns
SELECT
    CustomerID,
    Name_Clean,
    Email_Clean,
    Phone_Clean,
    Country_Clean,
    SignupDate_Clean,
    Category_Clean,
    OrderAmount_Clean,
    COUNT(*) AS occurrences
FROM customer_orders_clean
GROUP BY
    CustomerID,
    Name_Clean,
    Email_Clean,
    Phone_Clean,
    Country_Clean,
    SignupDate_Clean,
    Category_Clean,
    OrderAmount_Clean
HAVING COUNT(*) > 1;


-- FINAL DATA QUALITY AUDIT
SELECT
    COUNT(*) AS total_rows,

    SUM(CustomerID IS NULL) AS missing_customer_ids,
    SUM(Name_Clean IS NULL OR TRIM(Name_Clean) = '')
        AS missing_names,
    SUM(Email_Clean IS NULL) AS missing_emails,
    SUM(Phone_Clean IS NULL) AS missing_phones,
    SUM(Country_Clean IS NULL OR TRIM(Country_Clean) = '')
        AS missing_countries,
    SUM(SignupDate_Clean IS NULL) AS missing_signup_dates,
    SUM(Category_Clean IS NULL OR TRIM(Category_Clean) = '')
        AS missing_categories,
    SUM(OrderAmount_Clean IS NULL) AS missing_order_amounts

FROM customer_orders_clean;


-- FINAL CHECK 

SELECT
    COUNT(*) AS total_rows,
    COUNT(OrderAmount_Clean) AS non_missing_amounts,
    SUM(OrderAmount_Clean IS NULL) AS missing_amounts,
    MIN(OrderAmount_Clean) AS minimum_amount,
    MAX(OrderAmount_Clean) AS maximum_amount,
    ROUND(AVG(OrderAmount_Clean), 2) AS average_amount
FROM customer_orders_clean;

-- Investigate negative amounts
SELECT
    CustomerID,
    Name_Clean,
    OrderAmount,
    OrderAmount_Clean
FROM customer_orders_clean
WHERE OrderAmount_Clean < 0
ORDER BY OrderAmount_Clean;

-- Count negative amounts and check repeated values
SELECT
    COUNT(*) AS negative_amount_count,
    COUNT(DISTINCT OrderAmount_Clean)
        AS distinct_negative_amounts,
    MIN(OrderAmount_Clean) AS most_negative_amount,
    MAX(OrderAmount_Clean) AS least_negative_amount
FROM customer_orders_clean
WHERE OrderAmount_Clean < 0;

-- Checking the Final Table Structure
DESCRIBE customer_orders_clean;

-- Fixing Name Capitalisation in Name_Clean
DELIMITER $$

CREATE FUNCTION TitleCaseName(input_name VARCHAR(255))
RETURNS VARCHAR(255)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE result_name VARCHAR(255) DEFAULT '';
    DECLARE remaining_name VARCHAR(255);
    DECLARE current_word VARCHAR(255);
    DECLARE space_pos INT;

    SET remaining_name =
        TRIM(REGEXP_REPLACE(input_name, '[[:space:]]+', ' '));

    WHILE CHAR_LENGTH(remaining_name) > 0 DO
        SET space_pos = LOCATE(' ', remaining_name);

        IF space_pos = 0 THEN
            SET current_word = remaining_name;
            SET remaining_name = '';
        ELSE
            SET current_word = LEFT(remaining_name, space_pos - 1);
            SET remaining_name = SUBSTRING(remaining_name, space_pos + 1);
        END IF;

        SET result_name = CONCAT(
            result_name,
            IF(result_name = '', '', ' '),
            UPPER(LEFT(current_word, 1)),
            LOWER(SUBSTRING(current_word, 2))
        );
    END WHILE;

    RETURN result_name;
END$$

DELIMITER ;

UPDATE customer_orders_clean
SET Name_Clean = TitleCaseName(Name);

SELECT Name, Name_Clean
FROM customer_orders_clean
LIMIT 30;

-- Remaining data quality issues
SELECT 
    SUM(Email_Clean IS NULL) AS missing_emails,
    SUM(Phone_Clean IS NULL) AS missing_phones,
    SUM(OrderAmount_Clean IS NULL) AS missing_order_amounts,
    SUM(OrderAmount_Clean < 0) AS negative_order_amounts
FROM
    customer_orders_clean;

-- FINAL INSPECTION

 select database();
 use dirty_data_project;
 describe customer_orders_clean; 
 SELECT
    Name,
    Name_Clean,
    Email,
    Email_Clean,
    Phone,
    Phone_Clean
FROM customer_orders_clean
LIMIT 10;

SELECT * FROM customer_orders_clean;
 
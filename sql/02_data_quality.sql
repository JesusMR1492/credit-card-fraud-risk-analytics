-- =========================================================
-- CREDIT CARD FRAUD ANALYSIS & MONITORING
-- 02 - DATA QUALITY ASSESSMENT
-- =========================================================
--
-- Objective:
-- Validate the quality of the dataset before calculating
-- fraud monitoring KPIs.
--
-- Business questions:
-- • How large is the portfolio?
-- • Which fields are available?
-- • Are there missing values?
-- • Is the fraud target correctly encoded?
--
-- Data quality note:
-- During the initial import, the CSV header was accidentally
-- loaded as a data row. The issue was identified during the
-- validation of the target variable and corrected before
-- continuing with the analysis.
--
-- =========================================================


-- =========================================================
-- 1. PORTFOLIO SIZE
-- =========================================================
-- Business question:
-- How many transactions are included in the portfolio?

SELECT
    COUNT(*) AS total_transactions
FROM transactions;


-- =========================================================
-- 2. TABLE STRUCTURE
-- =========================================================
-- Business question:
-- Which variables are available for analysis?

PRAGMA table_info(transactions);


-- =========================================================
-- 3. MISSING VALUES
-- =========================================================
-- Business question:
-- Are there missing values in the key business fields?
--
-- We only validate the variables that will be used throughout
-- the project:
-- • Time
-- • Amount
-- • Class

SELECT
    SUM(CASE WHEN Time IS NULL THEN 1 ELSE 0 END) AS null_time,

    SUM(CASE WHEN Amount IS NULL THEN 1 ELSE 0 END) AS null_amount,

    SUM(CASE WHEN Class IS NULL THEN 1 ELSE 0 END) AS null_class

FROM transactions;


-- =========================================================
-- 4. VALIDATE TARGET VARIABLE
-- =========================================================
-- Business question:
-- Is the target variable correctly encoded?
--
-- Expected values:
-- 0 = Genuine transaction
-- 1 = Fraudulent transaction

SELECT
    Class,
    COUNT(*) AS transactions
FROM transactions
GROUP BY Class
ORDER BY Class;

-- =========================================================
-- KEY FINDINGS
-- =========================================================
--
-- • The portfolio contains 284,807 transactions.
--
-- • The dataset includes business-interpretable variables
--   (Time, Amount and Class) together with anonymised PCA
--   features (V1–V28).
--
-- • No missing values were found in the key business fields.
--
-- • The target variable is correctly encoded as a binary
--   classification:
--      0 = Genuine transaction
--      1 = Fraudulent transaction
--
-- • The dataset is suitable for portfolio-level fraud
--   monitoring and KPI calculation.
--
-- =========================================================
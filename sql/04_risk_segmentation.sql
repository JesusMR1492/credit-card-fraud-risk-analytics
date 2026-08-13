-- =========================================================
-- CREDIT CARD FRAUD ANALYSIS & MONITORING
-- 04 - RISK SEGMENTATION
-- =========================================================
--
-- Objective:
-- Segment the transaction portfolio by amount to identify
-- where fraud risk and economic losses are concentrated.
--
-- The analysis moves from portfolio distribution to fraud
-- incidence, economic impact and an initial evaluation of
-- high-value transactions as a potential monitoring signal.
--
-- =========================================================


-- =========================================================
-- 1. PORTFOLIO DISTRIBUTION BY AMOUNT BUCKET
-- =========================================================
-- Business question:
-- How is the transaction portfolio distributed across
-- different amount buckets?
--
-- Transactions are grouped into three simple business
-- segments:
--
-- • Low:    Amount < €50
-- • Medium: €50 - €200
-- • High:   Amount > €200
--
-- This provides the portfolio baseline before analysing
-- fraud incidence and economic impact.

WITH transaction_buckets AS (

    SELECT
        Amount,
        Class,

        CASE
            WHEN Amount < 50 THEN 'Low'
            WHEN Amount BETWEEN 50 AND 200 THEN 'Medium'
            ELSE 'High'
        END AS amount_bucket

    FROM transactions
)

SELECT
    amount_bucket,

    COUNT(*) AS total_transactions

FROM transaction_buckets

GROUP BY amount_bucket

ORDER BY
    CASE
        WHEN amount_bucket = 'Low' THEN 1
        WHEN amount_bucket = 'Medium' THEN 2
        ELSE 3
    END;


-- =========================================================
-- KEY FINDINGS
-- =========================================================
--
-- • Low-value transactions represent the largest portfolio
--   segment with 189,704 transactions.
--
-- • Medium-value transactions account for 66,266 cases.
--
-- • High-value transactions represent the smallest segment
--   with 28,837 transactions.
--
-- • This distribution provides the baseline for evaluating
--   whether fraud is disproportionately concentrated in
--   specific transaction-value segments.
--
-- =========================================================



-- =========================================================
-- 2. FRAUD RISK SEGMENTATION BY AMOUNT BUCKET
-- =========================================================
-- Business question:
-- How does fraud risk and financial impact vary across
-- different transaction amount buckets?
--
-- This analysis compares:
--
-- • Transaction volume
-- • Fraud transactions
-- • Fraud Rate
-- • Total transaction amount
-- • Fraud amount
-- • Share of total fraud losses
--
-- The objective is to identify which segments combine
-- higher fraud incidence with greater economic impact.

WITH transaction_buckets AS (

    SELECT
        Amount,
        Class,

        CASE
            WHEN Amount < 50 THEN 'Low'
            WHEN Amount BETWEEN 50 AND 200 THEN 'Medium'
            ELSE 'High'
        END AS amount_bucket

    FROM transactions
),

bucket_summary AS (

    SELECT
        amount_bucket,

        COUNT(*) AS total_transactions,

        SUM(
            CASE
                WHEN Class = 1 THEN 1
                ELSE 0
            END
        ) AS fraud_transactions,

        ROUND(
            100.0 *
            SUM(
                CASE
                    WHEN Class = 1 THEN 1
                    ELSE 0
                END
            )
            / COUNT(*),
            4
        ) AS bucket_fraud_rate_pct,

        ROUND(
            SUM(Amount),
            2
        ) AS total_amount_bucket,

        ROUND(
            SUM(
                CASE
                    WHEN Class = 1 THEN Amount
                    ELSE 0
                END
            ),
            2
        ) AS fraud_amount_bucket

    FROM transaction_buckets

    GROUP BY amount_bucket
),

portfolio_fraud_totals AS (

    SELECT
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ) AS total_fraud_amount

    FROM transactions
)

SELECT
    bucket_summary.amount_bucket,

    bucket_summary.total_transactions,

    bucket_summary.fraud_transactions,

    bucket_summary.bucket_fraud_rate_pct,

    bucket_summary.total_amount_bucket,

    bucket_summary.fraud_amount_bucket,

    ROUND(
        100.0 *
        bucket_summary.fraud_amount_bucket
        / portfolio_fraud_totals.total_fraud_amount,
        2
    ) AS share_of_fraud_losses_pct

FROM bucket_summary

CROSS JOIN portfolio_fraud_totals

ORDER BY
    CASE
        WHEN bucket_summary.amount_bucket = 'Low' THEN 1
        WHEN bucket_summary.amount_bucket = 'Medium' THEN 2
        ELSE 3
    END;


-- =========================================================
-- KEY FINDINGS
-- =========================================================
--
-- • Low-value transactions represent the largest share of
--   the portfolio (189,704 transactions), but account for
--   only 3.37% of total fraud losses.
--
-- • Medium-value transactions contain 102 fraud cases and
--   account for 18.52% of total fraud losses.
--
-- • High-value transactions represent the smallest segment
--   by transaction count (28,837), but have the highest
--   Fraud Rate at 0.2948%.
--
-- • High-value transactions generate €46.97K of the
--   €60.13K total fraud amount, representing 78.11% of
--   total fraud losses.
--
-- • The results indicate that high-value transactions
--   combine higher fraud incidence with substantially
--   greater economic impact and should therefore receive
--   greater monitoring attention.
--
-- =========================================================



-- =========================================================
-- 3. HIGH-VALUE TRANSACTION MONITORING
-- =========================================================
-- Business question:
-- Could transactions above €500 be prioritised for enhanced
-- fraud monitoring?
--
-- This analysis evaluates a simple amount-based signal:
--
--     Amount > 500
--
-- The objective is not to propose a final fraud rule, but
-- to evaluate whether a narrower high-value segment captures
-- a disproportionate share of fraud while limiting the
-- number of transactions requiring additional monitoring.
--
-- Metrics evaluated:
--
-- • Triggered transactions
-- • Trigger rate
-- • Fraud transactions detected
-- • Fraud Rate
-- • Fraud amount captured
-- • Fraud amount capture rate
-- • True positives
-- • False positives
-- • Precision
-- • Detection Rate / Recall
--
-- =========================================================


-- =========================================================
-- 3.1 FRAUD CONCENTRATION ABOVE €500
-- =========================================================
-- Business question:
-- How much fraud risk and economic loss is concentrated
-- in transactions above €500?

WITH high_value_summary AS (

    SELECT
        COUNT(*) AS transactions_above_500,

        SUM(
            CASE
                WHEN Class = 1 THEN 1
                ELSE 0
            END
        ) AS fraud_transactions_above_500,

        ROUND(
            100.0 *
            SUM(
                CASE
                    WHEN Class = 1 THEN 1
                    ELSE 0
                END
            )
            / COUNT(*),
            4
        ) AS fraud_rate_above_500_pct,

        ROUND(
            SUM(
                CASE
                    WHEN Class = 1 THEN Amount
                    ELSE 0
                END
            ),
            2
        ) AS fraud_amount_above_500

    FROM transactions

    WHERE Amount > 500
),

portfolio_totals AS (

    SELECT
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ) AS total_fraud_amount

    FROM transactions
)

SELECT
    high_value_summary.transactions_above_500,

    high_value_summary.fraud_transactions_above_500,

    high_value_summary.fraud_rate_above_500_pct,

    high_value_summary.fraud_amount_above_500,

    ROUND(
        100.0 *
        high_value_summary.fraud_amount_above_500
        / portfolio_totals.total_fraud_amount,
        2
    ) AS fraud_amount_capture_pct

FROM high_value_summary

CROSS JOIN portfolio_totals;


-- =========================================================
-- 3.2 RULE TRIGGER RATE
-- =========================================================
-- Business question:
-- What percentage of the entire portfolio would trigger
-- the Amount > €500 monitoring signal?

SELECT
    SUM(
        CASE
            WHEN Amount > 500 THEN 1
            ELSE 0
        END
    ) AS triggered_transactions,

    COUNT(*) AS total_transactions,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Amount > 500 THEN 1
                ELSE 0
            END
        )
        / COUNT(*),
        2
    ) AS rule_trigger_rate_pct

FROM transactions;


-- =========================================================
-- 3.3 RULE PERFORMANCE
-- =========================================================
-- Business question:
-- How effective would the Amount > €500 signal be at
-- identifying fraudulent transactions?
--
-- True Positive:
-- Transaction triggers the rule and is actually fraudulent.
--
-- False Positive:
-- Transaction triggers the rule but is legitimate.
--
-- Precision:
-- Percentage of triggered transactions that are fraud.
--
-- Detection Rate / Recall:
-- Percentage of all fraud cases detected by the rule.

WITH rule_results AS (

    SELECT
        SUM(
            CASE
                WHEN Amount > 500 THEN 1
                ELSE 0
            END
        ) AS triggered_transactions,

        SUM(
            CASE
                WHEN Amount > 500
                     AND Class = 1
                THEN 1
                ELSE 0
            END
        ) AS true_positive_transactions,

        SUM(
            CASE
                WHEN Amount > 500
                     AND Class = 0
                THEN 1
                ELSE 0
            END
        ) AS false_positive_transactions,

        SUM(
            CASE
                WHEN Class = 1 THEN 1
                ELSE 0
            END
        ) AS total_fraud_transactions

    FROM transactions
)

SELECT
    triggered_transactions,

    true_positive_transactions,

    false_positive_transactions,

    total_fraud_transactions,

    ROUND(
        100.0 *
        true_positive_transactions
        / triggered_transactions,
        2
    ) AS precision_pct,

    ROUND(
        100.0 *
        true_positive_transactions
        / total_fraud_transactions,
        2
    ) AS detection_rate_pct

FROM rule_results;


-- =========================================================
-- KEY FINDINGS - HIGH-VALUE TRANSACTION MONITORING
-- =========================================================
--
-- • Transactions above €500 represent 9,142 transactions,
--   equivalent to only 3.21% of the total portfolio.
--
-- • The segment contains 35 fraudulent transactions and
--   presents a Fraud Rate of 0.3828%, above both the overall
--   portfolio Fraud Rate and the broader High-value bucket.
--
-- • Fraud above €500 amounts to €31.19K, representing
--   51.88% of total fraud losses.
--
-- • The monitoring signal generates 35 true positives and
--   9,107 false positives, resulting in precision of only
--   0.38%.
--
-- • The rule detects 7.11% of all fraud cases despite
--   capturing more than half of the total fraud amount.
--
-- • This indicates that fraud above €500 is relatively rare
--   in case volume but disproportionately severe in terms
--   of financial impact.
--
-- • Transaction amount therefore provides a useful signal
--   for identifying high economic-risk exposure, but the
--   €500 threshold is not sufficiently precise to operate
--   as a standalone fraud detection rule.
--
-- • Additional risk indicators should be combined with
--   transaction amount to improve detection efficiency and
--   reduce the false-positive burden.
--
-- =========================================================
-- =========================================================
-- CREDIT CARD FRAUD ANALYSIS & MONITORING
-- 06 - POWER BI VIEWS
-- =========================================================
--
-- Objective:
-- Create clean SQL views that expose the main portfolio,
-- segmentation and monitoring KPIs required for Power BI.
--
-- SQL is used to prepare and standardise the analytical
-- outputs, while Power BI will be used for visualisation,
-- monitoring and business communication.
--
-- =========================================================


-- =========================================================
-- 1. PORTFOLIO SUMMARY
-- =========================================================
-- Power BI use:
-- Executive Overview KPI cards.

CREATE VIEW portfolio_summary AS

SELECT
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
    ) AS fraud_rate_pct,

    ROUND(
        SUM(Amount),
        2
    ) AS total_amount,

    ROUND(
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ),
        2
    ) AS fraud_amount,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        )
        / SUM(Amount),
        4
    ) AS fraud_amount_rate_pct,

    ROUND(
        AVG(Amount),
        2
    ) AS avg_transaction_amount,

    ROUND(
        AVG(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE NULL
            END
        ),
        2
    ) AS avg_fraud_amount

FROM transactions;

SELECT *
FROM portfolio_summary;


-- =========================================================
-- 2. FRAUD BY AMOUNT BUCKET
-- =========================================================
-- Power BI use:
-- Analyse fraud exposure and concentration across
-- transaction amount segments.
--
-- Amount buckets:
-- Low:    Amount < €50
-- Medium: Amount €50-€200
-- High:   Amount > €200
--
-- =========================================================

DROP VIEW IF EXISTS fraud_by_amount_bucket;

CREATE VIEW fraud_by_amount_bucket AS

WITH bucketed_transactions AS (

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
    amount_bucket,

    CASE
        WHEN amount_bucket = 'Low' THEN 1
        WHEN amount_bucket = 'Medium' THEN 2
        WHEN amount_bucket = 'High' THEN 3
    END AS bucket_order,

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
    ) AS fraud_rate_pct,

    ROUND(
        SUM(Amount),
        2
    ) AS total_amount,

    ROUND(
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ),
        2
    ) AS fraud_amount,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        )
        / portfolio_totals.total_fraud_amount,
        2
    ) AS fraud_amount_capture_pct

FROM bucketed_transactions

CROSS JOIN portfolio_totals

GROUP BY amount_bucket;

SELECT *
FROM fraud_by_amount_bucket
ORDER BY bucket_order;

-- =========================================================
-- =========================================================
-- 3. FRAUD BY TRANSACTION HOUR
-- =========================================================
-- Power BI use:
-- Analyse fraud concentration across the derived 24-hour
-- transaction cycle.
--
-- IMPORTANT:
-- transaction_hour is derived from elapsed seconds and should
-- not be interpreted as confirmed local clock time.
--
-- =========================================================

DROP VIEW IF EXISTS fraud_by_transaction_hour;

CREATE VIEW fraud_by_transaction_hour AS

WITH hourly_transactions AS (

    SELECT
        CAST(
            (Time % 86400) / 3600
            AS INTEGER
        ) AS transaction_hour,

        Amount,
        Class

    FROM transactions
)

SELECT
    transaction_hour,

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
    ) AS fraud_rate_pct,

    ROUND(
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ),
        2
    ) AS fraud_amount

FROM hourly_transactions

GROUP BY transaction_hour;

SELECT *
FROM fraud_by_transaction_hour
ORDER BY transaction_hour;

-- =========================================================
-- 4. MONITORING RULE COMPARISON
-- =========================================================
-- Power BI use:
-- Compare the operational and fraud-detection performance
-- of the three monitoring rules evaluated in the analysis.
--
-- Rule 1: Amount > €500
-- Rule 2: Derived transaction hour between 02 and 05
-- Rule 3: Amount > €500 AND derived hour between 02 and 05
--
-- =========================================================

DROP VIEW IF EXISTS monitoring_rule_comparison;

CREATE VIEW monitoring_rule_comparison AS

WITH transaction_features AS (

    SELECT
        Amount,
        Class,

        CAST(
            (Time % 86400) / 3600
            AS INTEGER
        ) AS transaction_hour

    FROM transactions
),

portfolio_totals AS (

    SELECT
        COUNT(*) AS total_transactions,

        SUM(
            CASE
                WHEN Class = 1 THEN 1
                ELSE 0
            END
        ) AS total_fraud_transactions,

        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ) AS total_fraud_amount

    FROM transaction_features
),

rule_1 AS (

    SELECT
        'Rule 1 - Amount > 500' AS rule_name,
        1 AS rule_order,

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
                WHEN Amount > 500
                     AND Class = 1
                THEN Amount
                ELSE 0
            END
        ) AS fraud_amount_captured

    FROM transaction_features
),

rule_2 AS (

    SELECT
        'Rule 2 - Hour 02-05' AS rule_name,
        2 AS rule_order,

        SUM(
            CASE
                WHEN transaction_hour BETWEEN 2 AND 5
                THEN 1
                ELSE 0
            END
        ) AS triggered_transactions,

        SUM(
            CASE
                WHEN transaction_hour BETWEEN 2 AND 5
                     AND Class = 1
                THEN 1
                ELSE 0
            END
        ) AS true_positive_transactions,

        SUM(
            CASE
                WHEN transaction_hour BETWEEN 2 AND 5
                     AND Class = 0
                THEN 1
                ELSE 0
            END
        ) AS false_positive_transactions,

        SUM(
            CASE
                WHEN transaction_hour BETWEEN 2 AND 5
                     AND Class = 1
                THEN Amount
                ELSE 0
            END
        ) AS fraud_amount_captured

    FROM transaction_features
),

rule_3 AS (

    SELECT
        'Rule 3 - Amount > 500 + Hour 02-05' AS rule_name,
        3 AS rule_order,

        SUM(
            CASE
                WHEN Amount > 500
                     AND transaction_hour BETWEEN 2 AND 5
                THEN 1
                ELSE 0
            END
        ) AS triggered_transactions,

        SUM(
            CASE
                WHEN Amount > 500
                     AND transaction_hour BETWEEN 2 AND 5
                     AND Class = 1
                THEN 1
                ELSE 0
            END
        ) AS true_positive_transactions,

        SUM(
            CASE
                WHEN Amount > 500
                     AND transaction_hour BETWEEN 2 AND 5
                     AND Class = 0
                THEN 1
                ELSE 0
            END
        ) AS false_positive_transactions,

        SUM(
            CASE
                WHEN Amount > 500
                     AND transaction_hour BETWEEN 2 AND 5
                     AND Class = 1
                THEN Amount
                ELSE 0
            END
        ) AS fraud_amount_captured

    FROM transaction_features
),

all_rules AS (

    SELECT * FROM rule_1

    UNION ALL

    SELECT * FROM rule_2

    UNION ALL

    SELECT * FROM rule_3
)

SELECT
    all_rules.rule_name,
    all_rules.rule_order,

    all_rules.triggered_transactions,
    all_rules.true_positive_transactions,
    all_rules.false_positive_transactions,

    ROUND(
        100.0 *
        all_rules.triggered_transactions
        / portfolio_totals.total_transactions,
        2
    ) AS trigger_rate_pct,

    ROUND(
        100.0 *
        all_rules.true_positive_transactions
        / all_rules.triggered_transactions,
        2
    ) AS precision_pct,

    ROUND(
        100.0 *
        all_rules.true_positive_transactions
        / portfolio_totals.total_fraud_transactions,
        2
    ) AS detection_rate_pct,

    ROUND(
        all_rules.fraud_amount_captured,
        2
    ) AS fraud_amount_captured,

    ROUND(
        100.0 *
        all_rules.fraud_amount_captured
        / portfolio_totals.total_fraud_amount,
        2
    ) AS fraud_amount_capture_pct

FROM all_rules

CROSS JOIN portfolio_totals;

SELECT *
FROM monitoring_rule_comparison
ORDER BY rule_order;
-- =========================================================
-- CREDIT CARD FRAUD ANALYSIS & MONITORING
-- 03 - PORTFOLIO SUMMARY
-- =========================================================
--
-- Objective:
-- Build the main portfolio-level fraud KPIs that will later
-- be used in the Executive Overview page of Power BI.
--
-- =========================================================


-- =========================================================
-- 1. EXECUTIVE PORTFOLIO KPIs
-- =========================================================
-- Business question:
-- What is the overall fraud profile of the transaction
-- portfolio?
--
-- This query provides the main portfolio-level KPIs used in
-- the Executive Overview dashboard:
--
-- • Total transactions
-- • Fraud transactions
-- • Genuine transactions
-- • Fraud Rate (%)
-- • Total transaction amount
-- • Total fraud amount
-- • Fraud Amount Rate (%)
-- • Average transaction amount
-- • Average fraudulent transaction amount
--
-- These metrics provide a high-level view of portfolio size,
-- fraud incidence and economic impact before performing
-- more detailed risk segmentation.

SELECT
    COUNT(*) AS total_transactions,

    SUM(
        CASE
            WHEN Class = 1 THEN 1
            ELSE 0
        END
    ) AS fraud_transactions,

    SUM(
        CASE
            WHEN Class = 0 THEN 1
            ELSE 0
        END
    ) AS genuine_transactions,

    ROUND(
        100.0
        * SUM(CASE WHEN Class = 1 THEN 1 ELSE 0 END)
        / COUNT(*),
        4
    ) AS fraud_rate_pct,

    ROUND(
        SUM(Amount),
        2
    ) AS total_transaction_amount,

    ROUND(
        SUM(
            CASE
                WHEN Class = 1 THEN Amount
                ELSE 0
            END
        ),
        2
    ) AS total_fraud_amount,

    ROUND(
        100.0
        * SUM(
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
    ) AS average_transaction_amount,

    ROUND(
        AVG(
            CASE
                WHEN Class = 1 THEN Amount
            END
        ),
        2
    ) AS average_fraud_amount

FROM transactions;


-- =========================================================
-- KEY FINDINGS
-- =========================================================
--
-- • The portfolio contains 284,807 transactions, of which
--   492 are fraudulent (Fraud Rate: 0.1727%).
--
-- • The portfolio processed €25.16M in transaction volume,
--   with €60.13K identified as fraudulent
--   (Fraud Amount Rate: 0.2390%).
--
-- • The average transaction amount is €88.35, while the
--   average fraudulent transaction amount is €122.21.
--
-- • Fraudulent transactions represent a very small share
--   of the portfolio but have a higher average value,
--   indicating a greater economic impact per transaction.
--
-- =========================================================
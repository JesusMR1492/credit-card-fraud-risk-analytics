# Credit Card Fraud Analysis & Monitoring

## Overview

This project analyses a portfolio of **284,807 credit card transactions** to identify fraud patterns, measure economic exposure and evaluate simple monitoring strategies.

The objective is not to build a machine-learning fraud model, but to approach the dataset from a **Risk / Portfolio Monitoring perspective**:

- Monitor portfolio-level fraud KPIs
- Identify segments with elevated fraud risk
- Analyse the economic concentration of fraud losses
- Evaluate monitoring rules using detection and operational metrics
- Translate SQL outputs into a Power BI monitoring dashboard

The project uses **SQL (SQLite)** for data validation, analysis, segmentation and monitoring-rule evaluation, with **Power BI** used for reporting and visualisation.

---

## Business Questions

The analysis focuses on several practical risk-monitoring questions:

1. What is the overall fraud profile of the portfolio?
2. Is fraud disproportionately concentrated in particular transaction amount segments?
3. Are there temporal patterns associated with elevated fraud risk?
4. Can simple monitoring rules improve fraud detection?
5. What trade-offs exist between fraud coverage, economic-loss capture and false-positive workload?

---

## Dataset

The analysis uses the public **Credit Card Fraud Detection** dataset containing European card transactions.

The dataset contains:

- **284,807 transactions**
- `Time` — seconds elapsed since the first transaction
- `Amount` — transaction amount
- `Class` — fraud indicator (`0 = genuine`, `1 = fraud`)
- `V1-V28` — anonymised PCA-transformed variables

The raw dataset is not included in this repository.

The analysis deliberately focuses primarily on the business-interpretable variables `Time`, `Amount` and `Class`, rather than building a predictive model from the anonymised PCA features.

---

## Data Quality

Before performing the analysis, SQL validation checks were used to assess:

- Portfolio size
- Table structure
- Missing values in key fields
- Fraud target encoding

No missing values were identified in `Time`, `Amount` or `Class`, and the target variable was confirmed as binary.

---

## Executive Portfolio KPIs

| KPI | Result |
|---|---:|
| Total Transactions | 284,807 |
| Fraud Transactions | 492 |
| Fraud Rate | 0.1727% |
| Total Transaction Amount | €25.16M |
| Fraud Amount | €60.13K |
| Fraud Amount Rate | 0.2390% |
| Average Transaction Amount | €88.35 |
| Average Fraud Transaction | €122.21 |

Fraud represents a very small proportion of transaction volume, but fraudulent transactions have a higher average value than the portfolio overall.

---

## Risk Segmentation

Transactions were segmented into three amount buckets:

- **Low:** < €50
- **Medium:** €50–€200
- **High:** > €200

The analysis identified a strong concentration of economic fraud exposure in the high-amount segment.

| Amount Segment | Transactions | Fraud Transactions | Fraud Rate | Share of Fraud Amount |
|---|---:|---:|---:|---:|
| Low | 189,704 | 305 | 0.1608% | 3.37% |
| Medium | 66,266 | 102 | 0.1539% | 18.52% |
| High | 28,837 | 85 | 0.2948% | 78.11% |

Although high-amount transactions represent the smallest segment by transaction count, they show the **highest fraud rate** and account for approximately **78% of total fraud losses**.

This indicates that transaction amount is an important dimension for prioritising economic risk.

---

## High-Amount Monitoring Signal

A narrower threshold of:

`Amount > €500`

was evaluated as a potential monitoring signal.

Results:

| Metric | Result |
|---|---:|
| Triggered Transactions | 9,142 |
| Trigger Rate | 3.21% |
| True Positives | 35 |
| False Positives | 9,107 |
| Precision | 0.38% |
| Detection Rate / Recall | 7.11% |
| Fraud Amount Captured | €31,194.90 |
| Fraud Amount Capture | 51.88% |

The threshold captures **more than half of total fraud losses while triggering only 3.21% of transactions**.

However, precision remains very low and only 7.11% of fraud cases are detected.

This makes transaction amount useful as a **risk-prioritisation signal**, but insufficient as a standalone fraud detection rule.

---

## Temporal Risk Analysis

The dataset does not contain a confirmed local transaction timestamp. `Time` represents seconds elapsed since the first transaction.

For exploratory monitoring purposes, a recurring 24-hour variable was therefore derived:

```sql
CAST((Time % 86400) / 3600 AS INTEGER)
```

This variable is interpreted as a **derived transaction cycle**, not literal customer local time.

The analysis identified elevated fraud rates during derived hours **02–05**, with particularly strong concentrations at hours 2 and 4.

This period was subsequently tested as a second monitoring signal.

---

## Monitoring Rule Comparison

Three simple monitoring strategies were evaluated:

**Rule 1** — Amount > €500  
**Rule 2** — Derived hour between 02 and 05  
**Rule 3** — Amount > €500 AND derived hour between 02 and 05

| Rule | Trigger Rate | Precision | Detection Rate | Fraud Amount Capture |
|---|---:|---:|---:|---:|
| Amount > €500 | 3.21% | 0.38% | 7.11% | 51.88% |
| Derived Hour 02–05 | 4.22% | 0.90% | 21.95% | 12.83% |
| Amount > €500 + Derived Hour 02–05 | 0.07% | 1.91% | 0.81% | 7.26% |

### Key Risk Insight

No single rule dominates across all monitoring objectives.

**Rule 1** provides the strongest economic-loss coverage, capturing **51.88% of total fraud amount**, but detects relatively few fraud cases.

**Rule 2** provides the strongest fraud-case coverage, detecting **21.95% of fraudulent transactions**, with better precision than the amount-only rule.

**Rule 3** produces the highest precision and dramatically reduces alert volume, but becomes too restrictive to provide meaningful portfolio-level fraud coverage.

The analysis illustrates an important monitoring trade-off:

> **Maximising fraud detection, minimising operational workload and maximising economic-loss capture are different objectives.**

A practical monitoring framework should therefore use multiple signals and prioritisation levels rather than rely on a single threshold.

---

# Power BI Dashboard

The SQL analysis was translated into a three-page Power BI dashboard designed for portfolio monitoring and management reporting.

## 1. Executive Overview

Portfolio-level KPIs and fraud concentration by transaction amount.

![Executive Overview](./dashboard/executive_overview.jpg)

---

## 2. Risk Segmentation

Temporal analysis of fraud incidence and economic impact across the derived transaction cycle.

![Risk Segmentation](dashboard/risk_segmentation.jpg)

---

## 3. Monitoring Rules

Comparison of monitoring strategies across trigger rate, precision, detection rate and fraud amount capture.

![Monitoring Rules](dashboard/monitoring_rules.jpg)

---

## SQL Workflow

The analysis is organised into six SQL scripts:

| Script | Purpose |
|---|---|
| `01_setup.sql` | Database structure |
| `02_data_quality.sql` | Data-quality validation |
| `03_portfolio_summary.sql` | Executive fraud KPIs |
| `04_risk_segmentation.sql` | Amount segmentation and high-amount monitoring |
| `05_monitoring_rules.sql` | Temporal analysis and monitoring-rule evaluation |
| `06_powerbi_views.sql` | Analytical views prepared for Power BI |

---

## Repository Structure

```text
risk-analytics-ai/
│
├── README.md
├── .gitignore
│
├── sql/
│   ├── 01_setup.sql
│   ├── 02_data_quality.sql
│   ├── 03_portfolio_summary.sql
│   ├── 04_risk_segmentation.sql
│   ├── 05_monitoring_rules.sql
│   └── 06_powerbi_views.sql
│
├── data/
│   └── processed/
│       ├── portfolio_summary.csv
│       ├── fraud_by_amount_bucket.csv
│       ├── fraud_by_transaction_hour.csv
│       └── monitoring_rule_comparison.csv
│
└── dashboard/
    ├── executive_overview.jpg
    ├── risk_segmentation.jpg
    └── monitoring_rules.jpg
```

The raw dataset and local SQLite database are excluded from version control.

---

## Tools & Skills Demonstrated

**SQL / SQLite**
- CTEs
- CASE statements
- Conditional aggregation
- GROUP BY
- SQL views
- Risk segmentation
- KPI calculation
- Rule-performance analysis

**Risk Analytics**
- Portfolio monitoring
- Fraud rate analysis
- Economic-loss concentration
- Risk segmentation
- Precision and recall
- False-positive analysis
- Monitoring-rule evaluation
- Operational trade-off analysis

**Power BI**
- KPI reporting
- Risk visualisation
- Segmentation dashboards
- Monitoring-rule comparison
- Executive reporting

---

## Limitations & Next Steps

This project evaluates intentionally simple, interpretable monitoring rules rather than a production fraud-detection system.

Key limitations include:

- PCA-transformed variables were not used for predictive modelling.
- The dataset does not provide confirmed local transaction timestamps.
- Monitoring rules were evaluated retrospectively on the same dataset used for exploratory analysis.
- No customer-level information is available for behavioural or cohort analysis.

Potential extensions include:

- Out-of-sample rule validation
- Additional rule combinations
- Customer-level behavioural features where available
- Automated monitoring thresholds
- Machine-learning benchmark models
- Cost-sensitive optimisation of false positives versus fraud losses

---

## Project Objective

This project was developed as a practical demonstration of how **SQL, portfolio analytics and Power BI** can be combined to move from raw transaction data to actionable risk-monitoring insights.
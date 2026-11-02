# Institutional Mutual Fund Analytics & Business Intelligence Platform

[![Python](https://img.shields.io/badge/Python-3.11%2B-blue?logo=python)](https://python.org)
[![SQL](https://img.shields.io/badge/SQL-SQLite%20Star%20Schema-green?logo=sqlite)](https://sqlite.org)
[![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?logo=powerbi)](https://powerbi.microsoft.com)
[![Data](https://img.shields.io/badge/Data-AMFI%20India%20%7C%20mfapi.in-orange)](https://amfiindia.com)
[![License](https://img.shields.io/badge/License-MIT-success)](LICENSE)

> **End-to-End Asset Management Intelligence Platform** — Analyzing **40 Mutual Fund Schemes**, **46,000 Daily NAV Valuations**, and **32,778 Retail Investor Transactions** to evaluate AMC market share, fund alpha generation, SEBI T-30 vs. B-30 geographic penetration, and SIP cohort retention.

---

## 📌 Executive Summary (2-Minute Skim)

| Dimension | Core Finding / Headline Metric | Business Impact |
|:---|:---|:---|
| **AMC Concentration** | Top 3 fund houses (SBI, ICICI Pru, HDFC) control **51.86% of total industry AUM** | Distribution scale heavily advantages large bank-backed AMCs. |
| **Geographic Penetration** | **34.14%** (₹120.23 Cr) of inflows originate from **B-30 emerging cities** | Average ticket size in B-30 (₹10,736) matches T-30 (₹10,747) identically. |
| **Direct vs. Regular Spread** | Regular plans carry a **68 bps annual TER cost drag** over Direct plans | Causes a **~7.2% reduction in terminal investor corpus** over 10 years. |
| **SIP Inflection Points** | Retail SIP retention drops from **88.5% at Month 1** to **61.8% at Month 3** | First 90 days are the critical operational window to stop mandate churn. |
| **Risk-Adjusted Alpha** | Top-decile equity funds deliver **1.18+ Sharpe** with low Beta (**0.84**) | Downside capital protection drives long-term compounding over high-beta speculation. |

---

## 🏢 Business Problem & Strategic Context

Asset Management Companies (AMCs) and Wealth Platforms face fierce competition from passive index funds, tightening SEBI expense ratio caps, and rising retail redemption volatility during market highs.

This platform bridges the gap between **Fund Quantitative Performance** (Alpha, Beta, Sharpe, Drawdown) and **AMC Commercial Economics** (AUM market share, distributor commission drag, B-30 expansion, and SIP lifetime value).

---

## 🏗️ Architecture & Data Engineering Pipeline

```
Raw AMFI NAV & Industry Feeds (CSV / REST API)
                    │
                    ▼
        ┌───────────────────────┐
        │   Python ETL Pipeline │  (Schema validation, missing value imputation,
        │  src/data_pipeline.py │   return compounding, date dimension builder)
        └───────────────────────┘
                    │
                    ▼
        ┌────────────────────────────────────────────────────────┐
        │  SQLite Analytical Data Warehouse (mutual_fund_dw.db)   │
        │  Star Schema: 3 Dimensions & 6 Fact Tables             │
        └────────────────────────────────────────────────────────┘
                    │
        ┌───────────┴─────────────────────────┐
        ▼                                     ▼
┌───────────────────────────────┐   ┌───────────────────────────────┐
│ Production Analytical SQL     │   │ Interactive Power BI Suite    │
│  - Window Functions (LAG/NTILE)│   │  - 5 Operational Dashboards   │
│  - Cohort Retention Matrices  │   │  - DAX Measures & Star Schema │
│  - T-30 vs B-30 Aggregations  │   │  - Executive KPI Summaries    │
└───────────────────────────────┘   └───────────────────────────────┘
```

---

## 📊 Relational Star Schema Architecture

The data warehouse in `data/processed/mutual_fund_dw.db` is modeled into:

- **`dim_fund`**: 40 schemes across Large Cap, Mid Cap, Small Cap, Flexi Cap, Debt, and Hybrid (TER, Category, Fund Manager, Benchmark).
- **`dim_investor`**: 5,000 unique investors with geographic classification (`city_tier`: T30 vs B30, state, income slab, age group).
- **`dim_date`**: Calendar dimension with Year, Quarter, Month, and Weekend indicators.
- **`fact_nav`**: 46,000 daily closing NAV records with pre-computed daily return percentages.
- **`fact_transactions`**: 32,778 SIP, Lumpsum, and Redemption records with payment mode and channel details.
- **`fact_aum`**: Quarterly AUM history and industry market share percentages for top AMCs.
- **`fact_performance`**: Pre-computed 1Y/3Y/5Y CAGR, Sharpe, Sortino, Alpha, Beta, Max Drawdown, VaR 95/99%, and Sector HHI.
- **`fact_portfolio_holdings`**: Portfolio holdings by equity symbol, sector, and portfolio weight.
- **`fact_benchmark_history`**: Benchmark indices daily closing levels (NIFTY 50, NIFTY Midcap 150).

---

## 📈 Power BI Executive Dashboards

The repository includes a ready-to-use 5-page Power BI dashboard suite (`dashboard/bluestock_mf_dashboard.pbix` and `dashboard/dashboard_preview.pdf`):

| View | Primary Focus | Visual Preview |
|:---|:---|:---:|
| **1. Executive Home** | Total AUM, active investors, category breakdown | `visuals/home_page.png` |
| **2. Industry Overview** | AUM growth trajectory, fund house market share, category inflows | `visuals/industry_overview.png` |
| **3. Fund Performance** | 1Y/3Y/5Y CAGR, Sharpe, Sortino, Alpha, Beta, Max Drawdown | `visuals/fund_performance.png` |
| **4. Investor Analytics** | Demographics, age groups, income slabs, cohort analysis | `visuals/investor_analytics.png` |
| **5. SIP & Market Trends** | Monthly SIP inflows, rolling Sharpe, sector concentration (HHI) | `visuals/sip_market_trends.png` |

---

## 💻 Key SQL Business Queries (`sql/02_advanced_business_analyst_queries.sql`)

1. **AMC Market Share & QoQ Growth**: Uses `LAG(aum_crore, 1) OVER (PARTITION BY fund_house ORDER BY month_end_date)` and `DENSE_RANK()`.
2. **Equity Alpha Decile Ranking**: Segments schemes using `NTILE(10) OVER (PARTITION BY category ORDER BY sharpe_ratio DESC)`.
3. **SEBI T-30 vs B-30 Geographic Penetration**: Compares urban vs emerging market contribution using windowed percentage shares.
4. **Investor Cohort Retention**: CTE-based cohort lifecycle tracking across months 0 to 6.
5. **Direct vs Regular Plan Cost Drag**: Measures commission spread and alpha penalty between plan variants.

---

## 📁 Repository Structure

```
Mutual_Fund_Analytics_Intelligence/
├── README.md                                  # Executive summary & documentation
├── problem_statement.md                       # Strategic business context for AMCs
├── requirements.txt                           # Python dependencies
├── data/
│   ├── raw/                                   # 10 raw CSV datasets & API dumps
│   └── processed/
│       └── mutual_fund_dw.db                  # Analytical SQLite Data Warehouse
├── sql/
│   ├── 01_schema.sql                          # Star Schema DDL (Tables & Indexes)
│   └── 02_advanced_business_analyst_queries.sql # 12 institutional analytical queries
├── src/
│   ├── data_pipeline.py                       # Automated ETL pipeline to SQLite
│   ├── financial_metrics.py                   # Quantitative metrics calculation engine
│   └── amfi_live_fetch.py                     # Live NAV fetcher via mfapi.in
├── dashboard/
│   ├── bluestock_mf_dashboard.pbix            # Interactive Power BI Dashboard
│   └── dashboard_preview.pdf                  # Complete dashboard PDF preview
├── visuals/                                   # High-resolution dashboard screenshots & charts
└── reports/
    ├── EXECUTIVE_BUSINESS_ANALYST_REPORT.md   # Complete analytical findings report
    └── INTERVIEW_DEFENSE_MASTER_GUIDE.md      # Technical interview Q&A defense cheat-sheet
```

---

## 🚀 How to Run the Pipeline

```bash
# 1. Clone or navigate to the project directory
cd D:/Resume/projects/Mutual_Fund_Analytics_Intelligence

# 2. Run the automated ETL pipeline to populate the Data Warehouse
python src/data_pipeline.py

# 3. Optional: Fetch live NAV valuations for benchmark schemes
python src/amfi_live_fetch.py

# 4. Open and explore the Power BI Dashboard
start dashboard/bluestock_mf_dashboard.pbix
```

---

*Authored by **Vivek Kumar** (MSc in Analytics, Tata Institute of Social Sciences). Developed for institutional asset management and wealth analytics portfolio demonstration.*


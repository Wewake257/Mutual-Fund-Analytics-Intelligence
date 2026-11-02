# Business Problem Statement: Mutual Fund Analytics & Business Intelligence

## Executive Business Context

Asset Management Companies (AMCs) and Wealth Management Distribution platforms (such as Motilal Oswal, HDFC AMC, ICICI Prudential, and FinTech brokers like Groww and Zerodha) operate in an increasingly competitive environment characterized by:
1. **SEBI Regulatory Pressure**: Strict oversight on Total Expense Ratio (TER) caps, mandatory categorization norms, and incentives for expanding retail investor penetration into Tier-2 and Tier-3 geographies (**B-30 vs. T-30**).
2. **Shift Toward Passive & Direct Investing**: Rapidly growing investor preference for direct mutual fund plans (0% distributor commission), putting pressure on traditional AMC distributor channels.
3. **SIP Volatility & Stoppage Risk**: While gross monthly industry Systematic Investment Plan (SIP) inflows have surged past ₹20,000+ Crore, portfolio churn, redemption spikes during market all-time highs, and SIP discontinuations severely erode Net Retained AUM.

---

## Core Business Questions for the Junior Business Analyst

This project addresses five critical strategic questions faced by AMC leadership and wealth operations:

1. **AUM & Market Share Dynamics**: Which AMCs and scheme categories are driving organic net inflows, and how does market share shift during rate-hiking vs. bull cycles?
2. **Risk-Adjusted Alpha vs. Benchmark**: Are actively managed equity funds justifying their higher Total Expense Ratios (TER) through statistically significant Alpha, Sharpe, and Sortino ratios compared to their TRI benchmarks?
3. **Geographic Penetration (T-30 vs. B-30)**: What proportion of retail folios and ticket sizes originate from B-30 emerging markets, and how does customer lifetime value differ across urban vs. semi-urban cohorts?
4. **Investor Retention & SIP Continuity**: What are the primary inflection points where retail investors pause or terminate their SIP mandates, and what demographic segments exhibit the highest retention?
5. **Direct vs. Regular Plan Cost Drag**: What is the quantifiable compounding return penalty borne by retail investors in regular plans due to distributor trail commissions?

---

## Technical & Analytical Objectives

- **Relational Data Architecture**: Design a clean, scalable dimensional model (Star Schema with 3 Dimensions and 6 Fact tables) capable of reporting across millions of transactions without performance degradation.
- **Advanced SQL Pipeline**: Implement complex CTEs and window functions (`LAG`, `LEAD`, `DENSE_RANK`, `NTILE`, rolling sums) to produce production-grade business metrics.
- **Power BI Decision Dashboards**: Build an executive 5-page interactive business intelligence reporting suite for cross-functional leadership (CEO, CIO, Head of Retail Distribution).
- **Automated Python ETL & Ingestion**: Build an automated data transformation and validation script that ingests live AMFI NAV feeds and integrates them into SQLite.

---

## Stakeholder Persona & Deliverable Map

| Stakeholder | Key Decisions Enabled | Primary Artifact |
|:---|:---|:---|
| **Chief Investment Officer (CIO)** | Fund manager risk oversight, downside volatility tracking, Alpha decile ranking | `fact_performance`, Sharpe/Sortino Analysis |
| **Head of Retail Distribution** | B-30 expansion strategy, distributor channel incentives, ticket size growth | T-30 vs. B-30 Geographic Dashboard |
| **Product & Marketing Lead** | Launching Direct vs. Regular variants, SIP retention campaigns | Cohort Analysis, SIP Continuity Model |
| **Senior Business Analyst** | Relational data integrity, SQL optimization, KPI governance | Star Schema, Analytical Queries (`.sql`) |


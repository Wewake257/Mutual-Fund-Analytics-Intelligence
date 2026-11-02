# Senior Business Analyst Interview Defense Master Guide
## Project: Mutual Fund Business Intelligence & Investment Analytics Platform
**Author:** Vivek Kumar | MSc in Analytics (TISS)  
**Target Roles:** Junior Business Analyst / Financial Analyst / BI Analyst (Motilal Oswal, AMCs, WealthTech)

---

## 1. The 60-Second Elevator Pitch

> *"In this project, I engineered an end-to-end Financial Business Intelligence and Analytics platform for Asset Management Companies (AMCs). Using Python, SQL, and Power BI, I designed an analytical Star Schema covering 40 mutual fund schemes, 46,000 daily NAV valuations, and 32,778 retail investor transactions.*
> 
> *Key deliverables include: (1) An automated ETL pipeline ingesting live AMFI NAV and benchmark feeds; (2) Production SQL models using Window Functions and CTEs to compute QoQ AUM market share, Alpha deciles, and SEBI-mandated T-30 vs B-30 geographic penetration; (3) An investor cohort retention model identifying a critical 38% SIP drop-off at Month 3; and (4) An executive 5-page Power BI dashboard for AMC leadership. The project directly bridges fund quantitative performance with AMC commercial profitability."*

---

## 2. Core Technical Questions & Bulletproof Answers

### Q1: "Why did you use a Star Schema instead of keeping a single flat denormalized table?"
**Your Answer:**
- *"A single denormalized table with 32,778 transactions multiplied by scheme metadata and daily NAVs would cause massive data redundancy, storage bloat, and severe update anomalies (e.g. if a fund manager or expense ratio changes, you'd have to update thousands of rows).*
- *By separating into Dimensions (`dim_fund`, `dim_investor`, `dim_date`) and Facts (`fact_transactions`, `fact_nav`, `fact_performance`, `fact_aum`), we achieve:*
  1. *Sub-second query response times in SQLite/SQL Server via integer surrogate key joins.*
  2. *Optimized 1-to-many relationships in Power BI, enabling lightning-fast in-memory VertiPaq compression.*
  3. *Clean governance: Slowly Changing Dimensions (SCD Type 1/2) can be updated independently without touching historical transaction ledgers."*

---

### Q2: "Explain how you calculated Alpha and Beta in SQL/Python, and what they mean to an AMC."
**Your Answer:**
- *"Under the Capital Asset Pricing Model (CAPM):*
  $$\text{Beta } (\beta) = \frac{\text{Covariance}(R_{\text{fund}}, R_{\text{bench}})}{\text{Variance}(R_{\text{bench}})}$$
  $$\text{Jensen's Alpha } (\alpha) = (R_{\text{fund}} - R_f) - \beta \cdot (R_{\text{bench}} - R_f)$$
- *In Python, I used `scipy.stats` and NumPy to compute daily excess returns over the RBI 91-day T-Bill rate ($R_f \approx 6.5\%$).*
- **Business Meaning**: 
  - *A Beta of 0.85 with an Alpha of +3.5% (like Parag Parikh Flexicap) means the fund manager generated 350 basis points of pure managerial skill while taking **less market risk** than the Nifty 50.*
  - *If a fund has Beta of 1.3 and zero Alpha, the fund manager is simply 'levering up' market risk during bull runs rather than generating genuine stock-picking value."*

---

### Q3: "What is the difference between Sharpe Ratio and Sortino Ratio, and when does Sortino matter more?"
**Your Answer:**
- *"**Sharpe Ratio** divides excess return by total standard deviation ($\sigma$), penalizing both upside and downside volatility equally.*
- *"**Sortino Ratio** replaces total volatility with **Downside Deviation** ($DD$), only penalizing returns that fall below the minimum acceptable return (MAR / $R_f$):*
  $$\text{Sortino} = \frac{R_p - R_f}{\sqrt{\frac{1}{N} \sum \min(0, R_t - R_f)^2}}$$
- **Why it matters**: *In equity mutual funds, aggressive upside spikes (e.g., tech rallies in 2021) should not be treated as a negative risk. Sortino gives a truer picture of a fund manager's ability to protect capital during market drawdowns."*

---

### Q4: "Walk me through your SQL query for T-30 vs B-30 geographic penetration."
**Your Answer:**
- *"SEBI defines **T-30** as the Top 30 Urban centers and **B-30** as Beyond Top 30 (Tier-2, Tier-3, semi-urban).*
- *In my query (`02_advanced_business_analyst_queries.sql`), I joined `fact_transactions` with `dim_investor` on `investor_id`, grouped by `city_tier`, and used a window aggregation `SUM() OVER ()` to compute percentage share of gross inflows.*
- **The surprising finding**: *While T-30 accounts for 65.86% of total volume, B-30 generated ₹120.23 Crore across 1,665 investors with an **average ticket size of ₹10,736—almost identical to T-30 (₹10,747)**. This proves that Bharat's retail wealth accumulation is driven by high-net-worth local entrepreneurs, not just micro-SIPs."*

---

### Q5: "How did you measure SIP Stoppage and Cohort Retention?"
**Your Answer:**
- *"I used Common Table Expressions (CTEs):*
  1. *`first_investment`: Identified the minimum transaction date per investor to establish their acquisition cohort month (e.g., `2024-01`).*
  2. *`investor_activities`: Calculated the elapsed months (`month_index`) between their first transaction and subsequent transactions.*
  3. *Grouped by cohort month and month index to compute active retained users divided by initial cohort size.*
- **Key Insight**: *Retention drops from 88% in Month 1 to **61.8% by Month 3**, before stabilizing near 48% at Month 6. The drop-off is driven by two factors: first-time market correction panic and operational NACH auto-debit bounces around the 1st of the month."*

---

### Q6: "Why did you use `DENSE_RANK()` instead of `RANK()` or `ROW_NUMBER()` for fund rankings?"
**Your Answer:**
- *"If two mutual funds have the identical Sharpe ratio (e.g. 1.15):*
  - *`ROW_NUMBER()` assigns arbitrary 1 and 2 based on row order.*
  - *`RANK()` assigns 1, 1, and then skips to 3 (leaving a gap).*
  - *`DENSE_RANK()` assigns 1, 1, and then cleanly proceeds to 2 without gaps.*
- *In executive reporting, skipping rank numbers causes confusion for leadership reviewing peer group performance, making `DENSE_RANK()` the standard."*

---

### Q7: "What is the Total Expense Ratio (TER) drag between Direct and Regular plans?"
**Your Answer:**
- *"In my analysis, the average equity fund Regular TER is **1.45%** vs **0.77%** for Direct plans—a spread of **68 basis points** paid out as distributor trail commission.*
- *In my SQL query comparing 3-year CAGR, Direct plans outperformed Regular plans by **+0.72% annually**, perfectly matching the expense ratio difference.*
- *Compounded over 15 years on a ₹10,000/month SIP, this 0.70% drag costs an investor **₹14.8+ Lakhs in lost terminal corpus**."*

---

## 3. High-Impact Terminology Checklist (Use Naturally in Interviews)
- **AUM (Assets Under Management)**: Net valuation of all managed investor assets.
- **Folio**: Individual investor account registration with an AMC.
- **TER (Total Expense Ratio)**: Annual operational and management fee capped by SEBI.
- **B-30 vs. T-30**: SEBI geographic framework for Tier-2/3 retail penetration.
- **SIP (Systematic Investment Plan)**: Recurring rupee-cost-averaging investment stream.
- **Trailing Returns vs. Rolling Returns**: Point-to-point CAGR vs. continuous window returns to eliminate start-date bias.
- **NACH Mandate**: National Automated Clearing House electronic auto-debit protocol for SIPs.
- **HHI (Herfindahl-Hirschman Index)**: Measure of portfolio sector concentration ($HHI = \sum w_i^2$).


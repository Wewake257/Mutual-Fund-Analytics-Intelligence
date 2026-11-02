-- ==============================================================================
-- Institutional Business Analyst SQL Portfolio Queries
-- Asset Management Companies (AMCs) & Wealth Management Platforms
-- Demonstrating: CTEs, Window Functions (LAG, LEAD, DENSE_RANK, NTILE, SUM OVER),
-- Aggregations, T-30 vs B-30 Geographic Analysis, and Churn/Stoppage Signals.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- QUERY 1: Fund House AUM Market Share & QoQ Growth using LAG() Window Function
-- Business Purpose: Track AMC competitive positioning and organic growth trajectory.
-- ------------------------------------------------------------------------------
WITH aum_ranked AS (
    SELECT 
        fund_house,
        month_end_date,
        aum_crore,
        LAG(aum_crore, 1) OVER (
            PARTITION BY fund_house 
            ORDER BY month_end_date
        ) AS prev_period_aum,
        SUM(aum_crore) OVER (
            PARTITION BY month_end_date
        ) AS total_industry_aum
    FROM fact_aum
)
SELECT 
    fund_house,
    month_end_date,
    aum_crore,
    ROUND(aum_crore * 100.0 / total_industry_aum, 2) AS market_share_pct,
    ROUND(
        (aum_crore - prev_period_aum) * 100.0 / NULLIF(prev_period_aum, 0), 2
    ) AS qoq_growth_pct,
    DENSE_RANK() OVER (
        PARTITION BY month_end_date 
        ORDER BY aum_crore DESC
    ) AS industry_rank
FROM aum_ranked
WHERE month_end_date = (SELECT MAX(month_end_date) FROM fact_aum)
ORDER BY aum_crore DESC;


-- ------------------------------------------------------------------------------
-- QUERY 2: Risk-Adjusted Alpha Decile Ranking across Equity Schemes using NTILE(10)
-- Business Purpose: Identify consistent alpha-generating fund managers vs index huggers.
-- ------------------------------------------------------------------------------
WITH fund_perf_enriched AS (
    SELECT 
        f.amfi_code,
        f.fund_house,
        f.scheme_name,
        f.category,
        f.sub_category,
        p.return_3yr_pct,
        p.sharpe_ratio,
        p.sortino_ratio,
        p.alpha,
        p.beta,
        p.max_drawdown_pct,
        NTILE(10) OVER (
            PARTITION BY f.category 
            ORDER BY p.sharpe_ratio DESC
        ) AS sharpe_decile,
        DENSE_RANK() OVER (
            PARTITION BY f.sub_category 
            ORDER BY p.alpha DESC
        ) AS category_alpha_rank
    FROM dim_fund f
    INNER JOIN fact_performance p ON f.amfi_code = p.amfi_code
    WHERE f.category = 'Equity' AND f.plan = 'Regular'
)
SELECT 
    fund_house,
    scheme_name,
    sub_category,
    return_3yr_pct,
    sharpe_ratio,
    sortino_ratio,
    alpha,
    beta,
    max_drawdown_pct,
    sharpe_decile,
    category_alpha_rank
FROM fund_perf_enriched
WHERE sharpe_decile = 1
ORDER BY sub_category, alpha DESC;


-- ------------------------------------------------------------------------------
-- QUERY 3: SEBI Mandated T-30 vs B-30 Geographic Penetration & AUM Contribution
-- Business Purpose: Evaluate retail expansion into Bharat (Tier-2/Tier-3 cities).
-- ------------------------------------------------------------------------------
SELECT 
    CASE 
        WHEN i.city_tier = 'T-30' THEN 'T-30 (Top 30 Urban Centers)'
        ELSE 'B-30 (Beyond 30 - Emerging Tier-2/3)'
    END AS geography_tier,
    COUNT(DISTINCT t.investor_id) AS active_investors,
    COUNT(t.transaction_id) AS total_transactions,
    ROUND(SUM(CASE WHEN t.transaction_type = 'SIP Inflow' THEN t.amount_inr ELSE 0 END) / 10000000.0, 2) AS sip_inflow_crore,
    ROUND(SUM(CASE WHEN t.transaction_type = 'Lumpsum' THEN t.amount_inr ELSE 0 END) / 10000000.0, 2) AS lumpsum_inflow_crore,
    ROUND(SUM(t.amount_inr) / 10000000.0, 2) AS total_inflow_crore,
    ROUND(
        SUM(t.amount_inr) * 100.0 / SUM(SUM(t.amount_inr)) OVER (), 2
    ) AS contribution_pct,
    ROUND(AVG(t.amount_inr), 0) AS average_ticket_size_inr
FROM fact_transactions t
INNER JOIN dim_investor i ON t.investor_id = i.investor_id
GROUP BY geography_tier
ORDER BY total_inflow_crore DESC;


-- ------------------------------------------------------------------------------
-- QUERY 4: Monthly SIP Continuity & Net Flow Retention (Inflows vs Redemptions)
-- Business Purpose: Track "SIP Stickiness" and early warning signs of liquidity bleed.
-- ------------------------------------------------------------------------------
WITH monthly_flows AS (
    SELECT 
        strftime('%Y-%m', transaction_date) AS txn_month,
        SUM(CASE WHEN transaction_type = 'SIP Inflow' THEN amount_inr ELSE 0 END) AS gross_sip_inflows,
        SUM(CASE WHEN transaction_type = 'Lumpsum' THEN amount_inr ELSE 0 END) AS gross_lumpsum_inflows,
        SUM(CASE WHEN transaction_type = 'Redemption' THEN amount_inr ELSE 0 END) AS total_redemptions,
        COUNT(DISTINCT CASE WHEN transaction_type = 'SIP Inflow' THEN investor_id END) AS active_sip_investors
    FROM fact_transactions
    GROUP BY strftime('%Y-%m', transaction_date)
)
SELECT 
    txn_month,
    ROUND(gross_sip_inflows / 10000000.0, 2) AS sip_crore,
    ROUND(gross_lumpsum_inflows / 10000000.0, 2) AS lumpsum_crore,
    ROUND(total_redemptions / 10000000.0, 2) AS redemption_crore,
    ROUND((gross_sip_inflows + gross_lumpsum_inflows - total_redemptions) / 10000000.0, 2) AS net_inflow_crore,
    ROUND(
        total_redemptions * 100.0 / NULLIF(gross_sip_inflows + gross_lumpsum_inflows, 0), 2
    ) AS redemption_to_inflow_ratio_pct,
    active_sip_investors,
    LAG(active_sip_investors, 1) OVER (ORDER BY txn_month) AS prev_month_sip_investors,
    ROUND(
        (active_sip_investors - LAG(active_sip_investors, 1) OVER (ORDER BY txn_month)) * 100.0 / 
        NULLIF(LAG(active_sip_investors, 1) OVER (ORDER BY txn_month), 0), 2
    ) AS sip_investor_growth_pct
FROM monthly_flows
ORDER BY txn_month;


-- ------------------------------------------------------------------------------
-- QUERY 5: Direct vs Regular Plan Total Expense Ratio (TER) Cost Drag Analysis
-- Business Purpose: Quantify compounding impact of distributor commissions on investor corpus.
-- ------------------------------------------------------------------------------
WITH plan_comparison AS (
    SELECT 
        fund_house,
        sub_category,
        MAX(CASE WHEN plan = 'Regular' THEN expense_ratio_pct END) AS regular_ter,
        MAX(CASE WHEN plan = 'Direct' THEN expense_ratio_pct END) AS direct_ter,
        MAX(CASE WHEN plan = 'Regular' THEN return_3yr_pct END) AS regular_3yr_cagr,
        MAX(CASE WHEN plan = 'Direct' THEN return_3yr_pct END) AS direct_3yr_cagr
    FROM dim_fund f
    LEFT JOIN fact_performance p ON f.amfi_code = p.amfi_code
    GROUP BY fund_house, sub_category
    HAVING regular_ter IS NOT NULL AND direct_ter IS NOT NULL
)
SELECT 
    fund_house,
    sub_category,
    regular_ter,
    direct_ter,
    ROUND(regular_ter - direct_ter, 2) AS commission_spread_pct,
    regular_3yr_cagr,
    direct_3yr_cagr,
    ROUND(direct_3yr_cagr - regular_3yr_cagr, 2) AS direct_alpha_spread_pct
FROM plan_comparison
ORDER BY commission_spread_pct DESC;


-- ------------------------------------------------------------------------------
-- QUERY 6: Investor Cohort Retention Analysis (Monthly Activity Persistence)
-- Business Purpose: Measure customer lifecycle drop-off across first-investment cohorts.
-- ------------------------------------------------------------------------------
WITH first_investment AS (
    SELECT 
        investor_id,
        strftime('%Y-%m', MIN(transaction_date)) AS cohort_month
    FROM fact_transactions
    GROUP BY investor_id
),
investor_activities AS (
    SELECT 
        t.investor_id,
        fi.cohort_month,
        strftime('%Y-%m', t.transaction_date) AS activity_month,
        (CAST(strftime('%Y', t.transaction_date) AS INT) - CAST(substr(fi.cohort_month, 1, 4) AS INT)) * 12 +
        (CAST(strftime('%m', t.transaction_date) AS INT) - CAST(substr(fi.cohort_month, 6, 2) AS INT)) AS month_index
    FROM fact_transactions t
    INNER JOIN first_investment fi ON t.investor_id = fi.investor_id
    GROUP BY t.investor_id, fi.cohort_month, activity_month, month_index
),
cohort_sizes AS (
    SELECT 
        cohort_month,
        COUNT(DISTINCT investor_id) AS total_cohort_users
    FROM first_investment
    GROUP BY cohort_month
)
SELECT 
    ia.cohort_month,
    cs.total_cohort_users,
    ia.month_index,
    COUNT(DISTINCT ia.investor_id) AS active_users,
    ROUND(COUNT(DISTINCT ia.investor_id) * 100.0 / cs.total_cohort_users, 2) AS retention_rate_pct
FROM investor_activities ia
INNER JOIN cohort_sizes cs ON ia.cohort_month = cs.cohort_month
WHERE ia.month_index BETWEEN 0 AND 6
GROUP BY ia.cohort_month, cs.total_cohort_users, ia.month_index
ORDER BY ia.cohort_month, ia.month_index;


-- ------------------------------------------------------------------------------
-- QUERY 7: Top 5 Schemes per Category by Sharpe Ratio using ROW_NUMBER()
-- Business Purpose: Recommend top performer per peer group for product advisory.
-- ------------------------------------------------------------------------------
WITH ranked_schemes AS (
    SELECT 
        f.category,
        f.sub_category,
        f.fund_house,
        f.scheme_name,
        p.return_1yr_pct,
        p.return_3yr_pct,
        p.sharpe_ratio,
        p.max_drawdown_pct,
        ROW_NUMBER() OVER (
            PARTITION BY f.sub_category 
            ORDER BY p.sharpe_ratio DESC
        ) AS category_rank
    FROM dim_fund f
    INNER JOIN fact_performance p ON f.amfi_code = p.amfi_code
    WHERE p.sharpe_ratio IS NOT NULL
)
SELECT 
    category,
    sub_category,
    category_rank,
    fund_house,
    scheme_name,
    return_3yr_pct,
    sharpe_ratio,
    max_drawdown_pct
FROM ranked_schemes
WHERE category_rank <= 3
ORDER BY category, sub_category, category_rank;


-- ------------------------------------------------------------------------------
-- QUERY 8: Tail Risk Outlier Detection (Schemes Exceeding Parametric VaR Thresholds)
-- Business Purpose: Compliance and risk desk oversight for extreme volatility events.
-- ------------------------------------------------------------------------------
SELECT 
    f.fund_house,
    f.scheme_name,
    f.category,
    f.risk_category,
    p.var_95_pct,
    p.var_99_pct,
    p.cvar_99_pct,
    p.max_drawdown_pct,
    CASE 
        WHEN p.cvar_99_pct < -8.0 THEN 'Critical Tail Exposure'
        WHEN p.cvar_99_pct < -5.0 THEN 'Elevated Volatility'
        ELSE 'Normal Risk Envelope'
    END AS risk_classification
FROM dim_fund f
INNER JOIN fact_performance p ON f.amfi_code = p.amfi_code
ORDER BY p.cvar_99_pct ASC
LIMIT 10;


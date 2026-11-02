-- ==============================================================================
-- Institutional Mutual Fund Business Intelligence Data Warehouse (Star Schema)
-- Relational Modeling for Asset Management Companies (AMCs) & Wealth Platforms
-- ==============================================================================

DROP TABLE IF EXISTS fact_portfolio_holdings;
DROP TABLE IF EXISTS fact_benchmark_history;
DROP TABLE IF EXISTS fact_transactions;
DROP TABLE IF EXISTS fact_nav;
DROP TABLE IF EXISTS fact_performance;
DROP TABLE IF EXISTS fact_aum;
DROP TABLE IF EXISTS dim_investor;
DROP TABLE IF EXISTS dim_fund;
DROP TABLE IF EXISTS dim_date;

-- ------------------------------------------------------------------------------
-- 1. DIMENSION TABLE: Fund Master
-- ------------------------------------------------------------------------------
CREATE TABLE dim_fund (
    amfi_code INTEGER PRIMARY KEY,
    fund_house TEXT NOT NULL,
    scheme_name TEXT NOT NULL,
    category TEXT NOT NULL,
    sub_category TEXT NOT NULL,
    plan TEXT NOT NULL,
    launch_date DATE,
    benchmark TEXT NOT NULL,
    expense_ratio_pct REAL NOT NULL,
    exit_load_pct REAL,
    min_sip_amount REAL,
    min_lumpsum_amount REAL,
    fund_manager TEXT,
    risk_category TEXT NOT NULL,
    sebi_category_code TEXT
);

-- ------------------------------------------------------------------------------
-- 2. DIMENSION TABLE: Date Dimension
-- ------------------------------------------------------------------------------
CREATE TABLE dim_date (
    date_id DATE PRIMARY KEY,
    year INTEGER NOT NULL,
    quarter INTEGER NOT NULL,
    month INTEGER NOT NULL,
    month_name TEXT NOT NULL,
    day INTEGER NOT NULL,
    day_of_week INTEGER NOT NULL,
    is_weekend INTEGER NOT NULL
);

-- ------------------------------------------------------------------------------
-- 3. DIMENSION TABLE: Investor Demographics
-- ------------------------------------------------------------------------------
CREATE TABLE dim_investor (
    investor_id TEXT PRIMARY KEY,
    age_group TEXT,                  -- 18-25, 26-35, 36-45, 46-55, 56+
    gender TEXT,
    state TEXT NOT NULL,
    city TEXT NOT NULL,
    city_tier TEXT NOT NULL,         -- T30 vs B30
    annual_income_lakh REAL,
    payment_mode TEXT,
    kyc_status TEXT
);

-- ------------------------------------------------------------------------------
-- 4. FACT TABLE: Historical NAV (Daily Valuation)
-- ------------------------------------------------------------------------------
CREATE TABLE fact_nav (
    nav_id INTEGER PRIMARY KEY AUTOINCREMENT,
    amfi_code INTEGER NOT NULL,
    nav_date DATE NOT NULL,
    nav REAL NOT NULL,
    daily_return_pct REAL,
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code),
    FOREIGN KEY (nav_date) REFERENCES dim_date(date_id)
);

CREATE INDEX idx_fact_nav_scheme_date ON fact_nav(amfi_code, nav_date);

-- ------------------------------------------------------------------------------
-- 5. FACT TABLE: Investor Transactions (SIP & Lumpsum)
-- ------------------------------------------------------------------------------
CREATE TABLE fact_transactions (
    transaction_id INTEGER PRIMARY KEY AUTOINCREMENT,
    investor_id TEXT NOT NULL,
    amfi_code INTEGER NOT NULL,
    transaction_date DATE NOT NULL,
    transaction_type TEXT NOT NULL,  -- SIP, Lumpsum, Redemption
    amount_inr REAL NOT NULL,
    payment_mode TEXT,
    kyc_status TEXT,
    FOREIGN KEY (investor_id) REFERENCES dim_investor(investor_id),
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code),
    FOREIGN KEY (transaction_date) REFERENCES dim_date(date_id)
);

CREATE INDEX idx_trans_investor ON fact_transactions(investor_id);
CREATE INDEX idx_trans_date ON fact_transactions(transaction_date);

-- ------------------------------------------------------------------------------
-- 6. FACT TABLE: Fund Risk & Performance Metrics
-- ------------------------------------------------------------------------------
CREATE TABLE fact_performance (
    amfi_code INTEGER PRIMARY KEY,
    return_1yr_pct REAL,
    return_3yr_pct REAL,
    return_5yr_pct REAL,
    cagr_since_inception REAL,
    sharpe_ratio REAL,
    sortino_ratio REAL,
    alpha REAL,
    beta REAL,
    max_drawdown_pct REAL,
    var_95_pct REAL,
    var_99_pct REAL,
    cvar_99_pct REAL,
    sector_hhi REAL,
    evaluation_date DATE NOT NULL,
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code)
);

-- ------------------------------------------------------------------------------
-- 7. FACT TABLE: Monthly AUM & Industry Aggregates
-- ------------------------------------------------------------------------------
CREATE TABLE fact_aum (
    aum_id INTEGER PRIMARY KEY AUTOINCREMENT,
    fund_house TEXT NOT NULL,
    month_end_date DATE NOT NULL,
    aum_crore REAL NOT NULL,
    num_schemes INTEGER,
    market_share_pct REAL
);

-- ------------------------------------------------------------------------------
-- 8. FACT TABLE: Scheme Portfolio Holdings
-- ------------------------------------------------------------------------------
CREATE TABLE fact_portfolio_holdings (
    holding_id INTEGER PRIMARY KEY AUTOINCREMENT,
    amfi_code INTEGER NOT NULL,
    stock_symbol TEXT NOT NULL,
    stock_name TEXT NOT NULL,
    sector TEXT NOT NULL,
    weight_pct REAL NOT NULL,
    market_value_cr REAL,
    portfolio_date DATE,
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code)
);

-- ------------------------------------------------------------------------------
-- 9. FACT TABLE: Benchmark Indices History
-- ------------------------------------------------------------------------------
CREATE TABLE fact_benchmark_history (
    date_id DATE NOT NULL,
    index_name TEXT NOT NULL,
    close_value REAL NOT NULL,
    daily_return_pct REAL,
    PRIMARY KEY (date_id, index_name)
);

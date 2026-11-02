"""
data_pipeline.py
----------------
Automated ETL pipeline to ingest raw AMFI and Mutual Fund transaction datasets,
perform schema harmonization, validation, and load into an analytical SQLite
Data Warehouse (mutual_fund_dw.db) conforming to the Star Schema.
"""

import os
import sqlite3
import pandas as pd
import numpy as np
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data" / "raw"
PROCESSED_DIR = ROOT / "data" / "processed"
DB_PATH = PROCESSED_DIR / "mutual_fund_dw.db"
SCHEMA_PATH = ROOT / "sql" / "01_schema.sql"

def get_connection():
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    return sqlite3.connect(DB_PATH)

def init_database():
    """Execute SQL schema to create star-schema tables."""
    print(f"[ETL] Initializing database at: {DB_PATH}")
    conn = get_connection()
    with open(SCHEMA_PATH, "r", encoding="utf-8") as f:
        schema_sql = f.read()
    conn.executescript(schema_sql)
    conn.commit()
    conn.close()
    print("[ETL] Star schema initialized successfully.")

def clean_fund_master() -> pd.DataFrame:
    """Ingest and validate fund master dimension."""
    df = pd.read_csv(RAW_DIR / "01_fund_master.csv")
    df["amfi_code"] = pd.to_numeric(df["amfi_code"], errors="coerce").fillna(0).astype(int)
    df["expense_ratio_pct"] = pd.to_numeric(df["expense_ratio_pct"], errors="coerce").fillna(1.0)
    df["exit_load_pct"] = pd.to_numeric(df["exit_load_pct"], errors="coerce").fillna(0.0)
    df["min_sip_amount"] = pd.to_numeric(df["min_sip_amount"], errors="coerce").fillna(500.0)
    df["min_lumpsum_amount"] = pd.to_numeric(df["min_lumpsum_amount"], errors="coerce").fillna(1000.0)
    df = df.drop_duplicates(subset=["amfi_code"])
    return df

def clean_investor_demographics() -> pd.DataFrame:
    """Derive unique investor demographics from transactions dataset."""
    df_tx = pd.read_csv(RAW_DIR / "08_investor_transactions.csv")
    cols = ["investor_id", "age_group", "gender", "state", "city", "city_tier", 
            "annual_income_lakh", "payment_mode", "kyc_status"]
    available_cols = [c for c in cols if c in df_tx.columns]
    df_inv = df_tx[available_cols].drop_duplicates(subset=["investor_id"])
    return df_inv

def clean_aum() -> pd.DataFrame:
    """Ingest fund house AUM history."""
    df = pd.read_csv(RAW_DIR / "03_aum_by_fund_house.csv")
    df["month_end_date"] = pd.to_datetime(df["date"]).dt.strftime("%Y-%m-%d")
    df["aum_crore"] = pd.to_numeric(df["aum_crore"], errors="coerce").fillna(0.0)
    df["num_schemes"] = pd.to_numeric(df["num_schemes"], errors="coerce").fillna(0).astype(int)
    
    totals = df.groupby("month_end_date")["aum_crore"].transform("sum")
    df["market_share_pct"] = (df["aum_crore"] / totals * 100).round(2)
    return df[["fund_house", "month_end_date", "aum_crore", "num_schemes", "market_share_pct"]]

def clean_nav_history() -> pd.DataFrame:
    """Ingest daily NAV records."""
    df = pd.read_csv(RAW_DIR / "02_nav_history.csv")
    df["amfi_code"] = pd.to_numeric(df["amfi_code"], errors="coerce").fillna(0).astype(int)
    date_col = "date" if "date" in df.columns else "nav_date"
    df["nav_date"] = pd.to_datetime(df[date_col]).dt.strftime("%Y-%m-%d")
    df["nav"] = pd.to_numeric(df["nav"], errors="coerce")
    df = df.dropna(subset=["nav"])
    df = df.sort_values(by=["amfi_code", "nav_date"])
    df["daily_return_pct"] = df.groupby("amfi_code")["nav"].pct_change() * 100
    df["daily_return_pct"] = df["daily_return_pct"].fillna(0.0).round(4)
    return df[["amfi_code", "nav_date", "nav", "daily_return_pct"]]

def clean_transactions() -> pd.DataFrame:
    """Ingest investor transactions and validate."""
    df = pd.read_csv(RAW_DIR / "08_investor_transactions.csv")
    df["amfi_code"] = pd.to_numeric(df["amfi_code"], errors="coerce").fillna(0).astype(int)
    df["transaction_date"] = pd.to_datetime(df["transaction_date"]).dt.strftime("%Y-%m-%d")
    df["amount_inr"] = pd.to_numeric(df["amount_inr"], errors="coerce").fillna(0.0)
    
    cols = ["investor_id", "amfi_code", "transaction_date", "transaction_type", "amount_inr"]
    if "payment_mode" in df.columns:
        cols.append("payment_mode")
    if "kyc_status" in df.columns:
        cols.append("kyc_status")
        
    return df[cols]

def clean_performance() -> pd.DataFrame:
    """Ingest scheme performance summary."""
    df = pd.read_csv(RAW_DIR / "07_scheme_performance.csv")
    df["amfi_code"] = pd.to_numeric(df["amfi_code"], errors="coerce").fillna(0).astype(int)
    df["evaluation_date"] = "2024-12-31"
    
    numeric_cols = [
        "return_1yr_pct", "return_3yr_pct", "return_5yr_pct", "cagr_since_inception",
        "sharpe_ratio", "sortino_ratio", "alpha", "beta", "max_drawdown_pct",
        "var_95_pct", "var_99_pct", "cvar_99_pct", "sector_hhi"
    ]
    for col in numeric_cols:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0.0)
        else:
            df[col] = 0.0
            
    return df[["amfi_code", "return_1yr_pct", "return_3yr_pct", "return_5yr_pct",
               "cagr_since_inception", "sharpe_ratio", "sortino_ratio", "alpha",
               "beta", "max_drawdown_pct", "var_95_pct", "var_99_pct", "cvar_99_pct",
               "sector_hhi", "evaluation_date"]]

def clean_holdings() -> pd.DataFrame:
    """Ingest portfolio holdings breakdown."""
    df = pd.read_csv(RAW_DIR / "09_portfolio_holdings.csv")
    df["amfi_code"] = pd.to_numeric(df["amfi_code"], errors="coerce").fillna(0).astype(int)
    df["weight_pct"] = pd.to_numeric(df["weight_pct"], errors="coerce").fillna(0.0)
    df["market_value_cr"] = pd.to_numeric(df["market_value_cr"], errors="coerce").fillna(0.0)
    cols = ["amfi_code", "stock_symbol", "stock_name", "sector", "weight_pct", "market_value_cr", "portfolio_date"]
    valid_cols = [c for c in cols if c in df.columns]
    return df[valid_cols]

def clean_benchmarks() -> pd.DataFrame:
    """Ingest benchmark index history."""
    df = pd.read_csv(RAW_DIR / "10_benchmark_indices.csv")
    df["date_id"] = pd.to_datetime(df["date"]).dt.strftime("%Y-%m-%d")
    df["close_value"] = pd.to_numeric(df["close_value"], errors="coerce")
    df = df.dropna(subset=["close_value"])
    df = df.sort_values(by=["index_name", "date_id"])
    df["daily_return_pct"] = df.groupby("index_name")["close_value"].pct_change() * 100
    df["daily_return_pct"] = df["daily_return_pct"].fillna(0.0).round(4)
    return df[["date_id", "index_name", "close_value", "daily_return_pct"]]

def build_date_dimension(start_date="2020-01-01", end_date="2025-12-31") -> pd.DataFrame:
    """Generate calendar date dimension."""
    dates = pd.date_range(start=start_date, end=end_date)
    df = pd.DataFrame({"date_id": dates.strftime("%Y-%m-%d")})
    df["year"] = dates.year
    df["quarter"] = dates.quarter
    df["month"] = dates.month
    df["month_name"] = dates.strftime("%B")
    df["day"] = dates.day
    df["day_of_week"] = dates.dayofweek
    df["is_weekend"] = (df["day_of_week"] >= 5).astype(int)
    return df

def run_etl():
    """Execute full ETL load into SQLite Data Warehouse."""
    init_database()
    conn = get_connection()

    print("[ETL] Ingesting Dimension: Fund Master...")
    dim_fund = clean_fund_master()
    dim_fund.to_sql("dim_fund", conn, if_exists="append", index=False)
    print(f"      -> {len(dim_fund)} funds loaded.")

    print("[ETL] Ingesting Dimension: Date...")
    dim_date = build_date_dimension()
    dim_date.to_sql("dim_date", conn, if_exists="append", index=False)
    print(f"      -> {len(dim_date)} dates generated.")

    print("[ETL] Ingesting Dimension: Investor Demographics...")
    dim_investor = clean_investor_demographics()
    dim_investor.to_sql("dim_investor", conn, if_exists="append", index=False)
    print(f"      -> {len(dim_investor)} unique investors loaded.")

    print("[ETL] Ingesting Fact: AUM...")
    fact_aum = clean_aum()
    fact_aum.to_sql("fact_aum", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_aum)} AUM records loaded.")

    print("[ETL] Ingesting Fact: NAV History...")
    fact_nav = clean_nav_history()
    fact_nav.to_sql("fact_nav", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_nav)} daily NAV records loaded.")

    print("[ETL] Ingesting Fact: Transactions...")
    fact_trans = clean_transactions()
    fact_trans.to_sql("fact_transactions", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_trans)} investor transactions loaded.")

    print("[ETL] Ingesting Fact: Scheme Performance...")
    fact_perf = clean_performance()
    fact_perf.to_sql("fact_performance", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_perf)} performance records loaded.")

    print("[ETL] Ingesting Fact: Portfolio Holdings...")
    fact_holdings = clean_holdings()
    fact_holdings.to_sql("fact_portfolio_holdings", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_holdings)} holdings records loaded.")

    print("[ETL] Ingesting Fact: Benchmark History...")
    fact_bench = clean_benchmarks()
    fact_bench.to_sql("fact_benchmark_history", conn, if_exists="append", index=False)
    print(f"      -> {len(fact_bench)} benchmark points loaded.")

    conn.close()
    print("\n[ETL] Database ETL Complete! Data Warehouse is ready for SQL and Power BI ingestion.")

if __name__ == "__main__":
    run_etl()

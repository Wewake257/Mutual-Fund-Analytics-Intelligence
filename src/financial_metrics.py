"""
financial_metrics.py
--------------------
Quantitative financial analytics module for evaluating mutual fund performance,
risk-adjusted returns, and tail risk against benchmark indices.
"""

import numpy as np
import pandas as pd
from scipy import stats

TRADING_DAYS = 252
RISK_FREE_RATE = 0.065  # 6.5% RBI Repo / 91-day T-Bill benchmark in India

def compute_cagr(start_val: float, end_val: float, years: float) -> float:
    """Compound Annual Growth Rate (CAGR)."""
    if start_val <= 0 or years <= 0:
        return 0.0
    return ((end_val / start_val) ** (1.0 / years) - 1.0) * 100

def compute_sharpe_ratio(daily_returns: pd.Series, rf: float = RISK_FREE_RATE) -> float:
    """
    Annualised Sharpe Ratio:
    (Annualised Return - Risk Free Rate) / Annualised Volatility
    """
    if len(daily_returns) < 2 or daily_returns.std() == 0:
        return 0.0
    daily_rf = (1 + rf) ** (1 / TRADING_DAYS) - 1
    excess_ret = daily_returns - daily_rf
    ann_excess = excess_ret.mean() * TRADING_DAYS
    ann_vol = daily_returns.std() * np.sqrt(TRADING_DAYS)
    return float(ann_excess / ann_vol)

def compute_sortino_ratio(daily_returns: pd.Series, rf: float = RISK_FREE_RATE) -> float:
    """
    Annualised Sortino Ratio:
    Penalises only downside volatility (returns below target/rf).
    """
    if len(daily_returns) < 2:
        return 0.0
    daily_rf = (1 + rf) ** (1 / TRADING_DAYS) - 1
    downside_returns = daily_returns[daily_returns < daily_rf] - daily_rf
    if len(downside_returns) == 0 or downside_returns.std() == 0:
        return 0.0
    downside_dev = np.sqrt((downside_returns ** 2).mean()) * np.sqrt(TRADING_DAYS)
    ann_ret = (daily_returns.mean() * TRADING_DAYS) - rf
    return float(ann_ret / downside_dev)

def compute_alpha_beta(fund_returns: pd.Series, benchmark_returns: pd.Series, rf: float = RISK_FREE_RATE):
    """
    Capital Asset Pricing Model (CAPM) Alpha and Beta:
    R_i - R_f = alpha + beta * (R_m - R_f) + epsilon
    """
    merged = pd.concat([fund_returns, benchmark_returns], axis=1).dropna()
    if len(merged) < 30:
        return 0.0, 1.0
    
    y = merged.iloc[:, 0]
    x = merged.iloc[:, 1]
    
    cov = np.cov(y, x)[0, 1]
    var_x = np.var(x)
    
    beta = float(cov / var_x) if var_x != 0 else 1.0
    
    ann_fund = y.mean() * TRADING_DAYS
    ann_bench = x.mean() * TRADING_DAYS
    alpha = float((ann_fund - rf) - beta * (ann_bench - rf)) * 100  # in percentage
    
    return round(alpha, 2), round(beta, 4)

def compute_max_drawdown(nav_series: pd.Series) -> float:
    """Maximum peak-to-trough decline over the valuation window."""
    if len(nav_series) < 2:
        return 0.0
    peak = nav_series.cummax()
    drawdown = (nav_series - peak) / peak
    return float(drawdown.min() * 100)

def compute_var_cvar(daily_returns: pd.Series, confidence: float = 0.99) -> tuple[float, float]:
    """
    Historical 1-day Value at Risk (VaR) and Conditional VaR (CVaR / Expected Shortfall).
    """
    if len(daily_returns) < 50:
        return 0.0, 0.0
    pct = (1.0 - confidence) * 100
    var = float(np.percentile(daily_returns, pct))
    tail_losses = daily_returns[daily_returns <= var]
    cvar = float(tail_losses.mean()) if len(tail_losses) > 0 else var
    return round(var, 2), round(cvar, 2)

def compute_hhi(weights: list[float]) -> float:
    """Herfindahl-Hirschman Index (HHI) for sector / portfolio concentration."""
    arr = np.array(weights)
    if arr.sum() > 0:
        arr = (arr / arr.sum()) * 100
    return float(np.sum(arr ** 2))


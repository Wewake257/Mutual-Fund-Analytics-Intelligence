"""
amfi_live_fetch.py
------------------
Automated live ingestion utility connecting to public AMFI / Open Mutual Fund APIs
(mfapi.in) to stream and refresh daily NAV prices for benchmark mutual funds.
"""

import requests
import pandas as pd
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data" / "raw"

# Sample AMFI codes for benchmark mutual fund schemes across categories
AMFI_SCHEMES = {
    "sbi_bluechip": 119551,
    "hdfc_top100": 100016,
    "icici_bluechip": 120503,
    "kotak_bluechip": 120841,
    "nippon_largecap": 118632,
    "axis_bluechip": 119092,
    "motilal_midcap": 127042,
    "parag_parikh_flexicap": 122639
}

def fetch_scheme_nav(scheme_name: str, amfi_code: int) -> pd.DataFrame:
    """Fetch complete historical NAV time-series for a single AMFI scheme."""
    url = f"https://api.mfapi.in/mf/{amfi_code}"
    print(f"[API] Fetching {scheme_name} (AMFI: {amfi_code})...")
    
    try:
        response = requests.get(url, timeout=10)
        if response.status_code == 200:
            data = response.json()
            if "data" in data and len(data["data"]) > 0:
                df = pd.DataFrame(data["data"])
                df["amfi_code"] = amfi_code
                df["scheme_name"] = scheme_name
                df["date"] = pd.to_datetime(df["date"], format="%d-%m-%Y").dt.strftime("%Y-%m-%d")
                df["nav"] = pd.to_numeric(df["nav"], errors="coerce")
                df = df.dropna(subset=["nav"]).sort_values("date")
                return df
        print(f"[API Warning] HTTP {response.status_code} for {scheme_name}")
    except Exception as e:
        print(f"[API Error] Failed to fetch {scheme_name}: {e}")
        
    return pd.DataFrame()

def sync_live_navs():
    """Batch fetch and persist latest historical NAVs."""
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    all_frames = []
    
    for name, code in AMFI_SCHEMES.items():
        df = fetch_scheme_nav(name, code)
        if not df.empty:
            out_file = RAW_DIR / f"{name}_nav.csv"
            df.to_csv(out_file, index=False)
            all_frames.append(df)
            print(f"      -> Saved {len(df)} records to {out_file.name}")
            
    if all_frames:
        combined = pd.concat(all_frames, ignore_index=True)
        print(f"\n[API Complete] Synchronized {len(combined)} daily NAV valuations across {len(all_frames)} funds.")
        return combined
    return pd.DataFrame()

if __name__ == "__main__":
    sync_live_navs()


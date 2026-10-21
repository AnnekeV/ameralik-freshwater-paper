"""prep02_fjord_profiles_am5_clean.py  -  AM5 CTD record: remove duplicate and rejected casts

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2025-12-05 (AM5.ipynb)

Why this file exists: the AM5 record (mid-fjord station, 2013-2022) contains rows that
    are exact copies, and on a few dates two casts. The model comparison needs one
    profile per date, so exact copies are dropped and five chosen casts are removed.
In:      data/raw/DataAM5-1.csv   (AM5 CTD profiles, Greenland Ecosystem Monitoring / GCRC)
Out:     data/interim/AM5_no_duplicates.csv
Run:     python src/preprocessing/prep02_fjord_profiles_am5_clean.py   (environment-preprocessing-ctd.yml)
Checked: output compared with the file used for Ameralik_AM5.mat (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/AM5.ipynb (last worked on
2025-12-05): cells 1, 2, 3 (the duplicate removal), 7 and 8, code unchanged except for paths.
The inspection plots (cells 4, 9, 10) and an unused filter (cells 5, 6) are left out.
"""
import sys
from pathlib import Path
import pandas as pd

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import DATA

# --- notebook cells 1-2: read, add a datetime column ---
df = pd.read_csv(DATA / "raw" / "DataAM5-1.csv")
df["time"] = pd.to_datetime(df.Date, format="%Y%m%d")

# --- notebook cell 3: drop exact duplicates (all columns equal), keep the first ---
exact_duplicates = df.duplicated(keep='first')  # True if row is an exact duplicate
df_cleaned = df[~exact_duplicates].copy()

# --- notebook cell 7: remove the casts judged not representative (dates with two casts) ---
df_chosen = df_cleaned[~(df_cleaned["Cast"] == "SA13153")]
df_chosen = df_chosen[~(df_chosen["Cast"] == "AM17024")]
df_chosen = df_chosen[~(df_chosen["Cast"] == "AM22033")]
# also remove 20013 and 20015
df_chosen = df_chosen[~(df_chosen["Cast"] == "AM20013")]
df_chosen = df_chosen[~(df_chosen["Cast"] == "AM20015")]
# Sort by Depth first, then time
df_chosen = df_chosen.sort_values(by=['Depth', 'time']).reset_index(drop=True)

# --- notebook cell 8: write, sorted by time then depth ---
out = DATA / "interim" / "AM5_no_duplicates.csv"
out.parent.mkdir(parents=True, exist_ok=True)
df_chosen.sort_values(by=['time', 'Depth']).reset_index(drop=True).to_csv(out, index=False)
print(f"Wrote {out} ({len(df_chosen)} rows, {len(df) - len(df_chosen)} removed)")

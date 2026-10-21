"""prep01_shelf_profiles_gf3.py  -  GF3 shelf CTD casts -> model boundary forcing

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2025-12-05 (inspect_ctd.ipynb)

Why this file exists: FjordRPM needs the water column outside the sill as boundary
    forcing. These are the near-monthly casts at station GF3, at the mouth of Nuup
    Kangerlua, outside the Ameralik sill (Greenland Ecosystem Monitoring).
In:      raw Seabird casts and station lists in <AMERALIK_RAW_OBS>/CTD/:
         2018/HS/HS*.cnv + 2018/2018.csv,  2019/Cnv_6634/*.cnv + 2019/2019_2.csv
Out:     data/interim/CTDs/<yyyymmdd>_<cast>.csv   one file per GF3 cast (the model reads 26)
         data/interim/CTDs/GF3_2018_2019.nc        all casts together (Fig. 3a,b)
Run:     python src/preprocessing/prep01_shelf_profiles_gf3.py   (environment-preprocessing-ctd.yml)
Checked: output compared with the files the paper runs used (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/inspect_ctd.ipynb (last worked on
2025-12-05): the cells that write the CSV and netCDF files, code unchanged except for paths.
The profile plots per cast and the separate GF3_2018.nc / GF3_2019.nc files (not used) are left out.
"""

# --- notebook cell 0 ---
import ctd
import os
import sys
from pathlib import Path
import pandas as pd
import xarray as xr
import numpy as np

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import DATA, raw

RAW_CTD = raw("obs") / "CTD"
OUT = DATA / "interim" / "CTDs"
OUT.mkdir(parents=True, exist_ok=True)

# --- notebook cell 3: station lists (date, time, station name per cast) ---
metadata2018  = RAW_CTD / '2018/2018.csv'
metadata2019  = RAW_CTD / '2019/2019_2.csv'

# Read the CSV, skip empty lines and redundant headers
df18 = pd.read_csv(
    metadata2018,
    skip_blank_lines=True
)

# skip lines that are empty
df18 = df18.dropna(how='all')
df_GF3_2018 = df18[df18['St.'] == 'GF3'].set_index('St.No.')

df19 = pd.read_csv(
    metadata2019,
    skip_blank_lines=True
)
df19 = df19.dropna(how='all')
df19_GF3 = df19[df19['St.'] == 'GF3'].set_index('St.No.')

# --- notebook cell 6: one CSV per cast, with readable column names ---
def prepare_cast_for_csv(cast, CTD_name):
       # Old
       column_names_cnv= ['Pressure [dbar]', 'timeJ', 'tv290C', 'c0S/m', 'flSP', 'par',
              'sbox0Mm/Kg', 'seaTurbMtr', 'scan', 'depSM', 'sal00', 'potemp090C',
              'sigma-é00', 'density00', 'svCM', 'flag']
       #New
       column_names_csv= ['pressure', 'timeJ', 'tv290C', 'c0S/m', 'flSP', 'par',
              'sbox0Mm/Kg', 'seaTurbMtr', 'scan', 'depSM', 'salinity', 'potential_temperature',
              'sigma-é00', 'density00', 'svCM', 'flag']
       dict_rename_columns = dict(zip(column_names_cnv, column_names_csv))

       cast_for_csv = cast.copy().reset_index()
       cast_for_csv.rename(columns = dict_rename_columns, inplace=True)
       cast_for_csv['CTD_name'] = CTD_name
       cast_for_csv.to_csv(OUT / f"{cast_for_csv['datedatetime'][0].strftime('%Y%m%d')}_{CTD_name}.csv")

# --- notebook cell 8: GF3 casts of 2018 ---
CTD_names_2018 = ["HS180110",
"HS180226",
"HS180312",
"HS180419",
"HS180524",
"HS180619",
"HS180730",
"HS180824",
"HS180924",
"HS181119",
"HS181128",
"HS181217"]

folder_2018 = RAW_CTD / '2018/HS'

# --- notebook cell 11 ---
list_of_datasets_2018 = []
for i in range(len(CTD_names_2018)):
    df_GF3_2018.loc[CTD_names_2018[i]]

    # check if file exists
    filepath = f"{folder_2018}/{CTD_names_2018[i]}.cnv"
    if not os.path.isfile(filepath):
        print(f"File not found: {filepath}")
        continue

    cast = ctd.from_cnv(f"{folder_2018}/{CTD_names_2018[i]}.cnv")
    date = df_GF3_2018.loc[CTD_names_2018[i], 'YYYYMMDD']
    UTC = df_GF3_2018.loc[CTD_names_2018[i], 'UTC']
    date_UTC = f"{date} {UTC}"
    datedatetime = pd.to_datetime(date_UTC, format='%d/%m/%Y %H%M')
    cast['datedatetime'] = datedatetime
    prepare_cast_for_csv(cast,CTD_names_2018[i])

    da = cast.reset_index().set_index(["Pressure [dbar]", 'datedatetime']).to_xarray()
    da = da.assign(CTDname=('datedatetime', [CTD_names_2018[i]]))

    list_of_datasets_2018.append(da)
ds_2018 = xr.concat(list_of_datasets_2018, dim='datedatetime')

ds_2018 = ds_2018.sortby('datedatetime')

# --- notebook cell 16: GF3 casts of 2019 ---
folder_2019_1 = RAW_CTD / "2019/Cnv_6634"

# --- notebook cell 19 ---
list_of_datasets_2019 = []
for i in range(len(df19_GF3.index)):
    CTD_name = df19_GF3.index[i]

    # check if file exists
    filepath = f"{folder_2019_1}/{CTD_name}.cnv"
    if not os.path.isfile(filepath):
        print(f"File not found: {filepath}")
        continue

    cast = ctd.from_cnv(f"{folder_2019_1}/{CTD_name}.cnv")
    date = df19_GF3.loc[CTD_name, 'YYYYMMDD']
    UTC = df19_GF3.loc[CTD_name, 'UTC']
    date_UTC = f"{date} {UTC}"
    datedatetime = pd.to_datetime(date_UTC, format='%Y%m%d %H%M')
    cast['datedatetime'] = datedatetime
    prepare_cast_for_csv(cast,CTD_name)
    da = cast.reset_index().set_index(["Pressure [dbar]", 'datedatetime']).to_xarray()
    da = da.assign(CTDname=('datedatetime', [CTD_name]))
    list_of_datasets_2019.append(da)

ds_2019 = xr.concat(list_of_datasets_2019, dim='datedatetime')
# sort by datetime
ds_2019 = ds_2019.sortby('datedatetime')

# --- notebook cell 21 (only the line that joins both years) ---
ds_2018_2019 = xr.concat([ds_2018, ds_2019], dim='datedatetime')

# --- notebook cell 25: netCDF with all casts (variable names made netCDF-safe) ---
import re

def clean_name(name):
    # Replace invalid characters with underscores
    return re.sub(r'[^0-9a-zA-Z_]', '_', name)

ds_2018_2019 = ds_2018_2019.rename_vars({v: clean_name(v) for v in ds_2018_2019.variables})
ds_2018_2019.to_netcdf(OUT / 'GF3_2018_2019.nc')

print(f"Wrote {len(list(OUT.glob('20*.csv')))} cast files and GF3_2018_2019.nc to {OUT}")

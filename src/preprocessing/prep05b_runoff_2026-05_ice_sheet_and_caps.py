"""prep05b_runoff_2026-05_ice_sheet_and_caps.py  -  yearly 1 km RACMO files -> GrIS and GIC runoff

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2026-05-26 (prepare_gris_gic_runoff.py)

Why this file exists: the downscaled 1 km RACMO2.3p2 runoff comes as one file per year and
    covers all ice. This joins the years and splits the runoff into the ice sheet (GrIS)
    and the peripheral glaciers / ice caps (GIC), so prep05c can sum each over its part of
    the Ameralik catchment.
In:      <AMERALIK_RAW_RACMO>/Freshwater_in_fjords/Zenodo_data/Monthly_downscaled_runoff_GrIS_GIC/
             runoff.<year>.BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc.gz   (1990-2025, variable runoffcorr)
         <AMERALIK_RAW_RACMO>/FutureFresh/data/runoff/masks/Icemask_Topo_Iceclasses_lon_lat_average_1km.nc
Out:     <AMERALIK_RACMO_OUT>/runoff.GrIS.<y0>-<y1>.BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc
         <AMERALIK_RACMO_OUT>/runoff.GIC.<y0>-<y1>.BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc
         (AMERALIK_RACMO_OUT defaults to <AMERALIK_RAW_RACMO>/RACMO2.3p2/FGRN055/Downscaling_GR/Monthly,
         where prep05c reads them)
Method:  GrIS = Promicemask 3, GIC = Promicemask 1 or 2.
Memory:  all years at once need about 7 GB, plus the two masked copies. AMERALIK_YEARS="2015-2020"
         limits the run to those years (used for checking); the default is all years, as originally.
Run:     python src/preprocessing/prep05b_runoff_2026-05_ice_sheet_and_caps.py   (environment-preprocessing-racmo.yml)
Checked: output compared with the files of 2026-05-26 (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/prepare_gris_gic_runoff.py
(2026-05-26): steps 2, 3, 4 and 7, code unchanged except for paths and the optional year
range. The inspection (step 1), QC plots (steps 3, 5, 6) and the read-back check are left out.
"""
import os
import sys
from pathlib import Path

import numpy as np
import xarray as xr

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import raw

# ------------------------------------------------------------------ #
# Paths
# ------------------------------------------------------------------ #
ext = raw("racmo")
DIR_YEARLY        = ext / "Freshwater_in_fjords/Zenodo_data/Monthly_downscaled_runoff_GrIS_GIC"
FILE_MASK_1KM_ICE = ext / "FutureFresh/data/runoff/masks/Icemask_Topo_Iceclasses_lon_lat_average_1km.nc"
DIR_OUT           = Path(os.environ.get("AMERALIK_RACMO_OUT", ext / "RACMO2.3p2/FGRN055/Downscaling_GR/Monthly"))
DIR_OUT.mkdir(parents=True, exist_ok=True)
YEARS = os.environ.get("AMERALIK_YEARS")   # e.g. "2015-2020"; None = all years

RUNOFF_VAR   = "runoffcorr"
GRIS_VAL     = 3
GIC_VALS     = [1, 2]

# ------------------------------------------------------------------ #
# STEP 2 — Load and concatenate all years (lazy)
# ------------------------------------------------------------------ #
# preprocess drops LAT/LON/Icemask etc. which differ slightly between
# files due to gz floating-point noise and would cause a MergeError.
files = sorted(str(f) for f in DIR_YEARLY.glob("*.nc.gz"))
if YEARS:
    y0, y1 = (int(y) for y in YEARS.split("-"))
    files = [f for f in files if y0 <= int(Path(f).name.split(".")[1]) <= y1]
print(f"Found {len(files)} yearly files ({Path(files[0]).name} → {Path(files[-1]).name})")

def preprocess(ds):
    return ds[[RUNOFF_VAR]]

ds_all = xr.open_mfdataset(
    files,
    engine="scipy",
    combine="nested",
    concat_dim="time",
    parallel=False,      # scipy is not thread-safe
    preprocess=preprocess,
)

runoff_all = ds_all[RUNOFF_VAR]
for dim in list(runoff_all.dims):
    if runoff_all.sizes[dim] == 1 and dim != "time":
        runoff_all = runoff_all.isel({dim: 0}, drop=True)

# ------------------------------------------------------------------ #
# STEP 3 — Build GrIS and GIC masks
# ------------------------------------------------------------------ #
masks_ice = xr.open_dataset(FILE_MASK_1KM_ICE)
prom = masks_ice["Promicemask"].values
if prom.ndim == 3:
    prom = prom.squeeze(axis=0)

mask_gris = (prom == GRIS_VAL)
mask_gic  = np.isin(prom, GIC_VALS)

# ------------------------------------------------------------------ #
# STEP 4 — Load into memory once, then apply masks
# ------------------------------------------------------------------ #
print("Loading all data into memory (single gz decompression pass)…")
runoff_loaded = runoff_all.compute()   # numpy-backed after this

runoff_gris = runoff_loaded.where(mask_gris)
runoff_gic  = runoff_loaded.where(mask_gic)

# ------------------------------------------------------------------ #
# STEP 7 — Save
# ------------------------------------------------------------------ #
# Derive year range from the actual data so the filename is always accurate
_y0 = int(runoff_all.time.dt.year.values[0])
_y1 = int(runoff_all.time.dt.year.values[-1])
_STEM = "BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM"

OUT_GRIS = DIR_OUT / f"runoff.GrIS.{_y0}-{_y1}.{_STEM}.nc"
OUT_GIC  = DIR_OUT / f"runoff.GIC.{_y0}-{_y1}.{_STEM}.nc"

def save_masked(runoff_da, label, out_path):
    ds_out = runoff_da.to_dataset(name=RUNOFF_VAR)
    ds_out.attrs = ds_all.attrs
    ds_out.attrs["mask_applied"] = label
    ds_out.attrs["history"] = (
        "Concatenated from per-year .nc.gz files (1990-2025), "
        f"masked to {label} pixels using Promicemask."
    )
    encoding = {RUNOFF_VAR: {"dtype": "float32", "zlib": True, "complevel": 4}}
    ds_out.to_netcdf(out_path, encoding=encoding)
    ds_out.close()
    print(f"Saved → {out_path}")

save_masked(runoff_gris, f"GrIS (Promicemask=={GRIS_VAL})",     OUT_GRIS)
save_masked(runoff_gic,  f"GIC (Promicemask in {GIC_VALS})",    OUT_GIC)

masks_ice.close()
ds_all.close()

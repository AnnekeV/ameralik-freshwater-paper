"""prep05a_runoff_2026-05_tundra_to_1km.py  -  RACMO tundra runoff 5.5 km -> 1 km grid

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2026-05-26 (reproject_runoff.py)

Why this file exists: RACMO2.3p2 gives tundra (ice-free land) runoff on its native 5.5 km
    grid, while the ice-sheet and ice-cap runoff and the Ameralik catchment masks are on
    the 1 km downscaling grid. This puts tundra runoff on the 1 km grid, masking to
    ice-free land before and after, so the three sources can be added cell by cell (prep05c).
In:      <AMERALIK_RAW_RACMO>/Freshwater_in_fjords/
             runoff_monthlyS_FGRN055_BN_RACMO2.3p2_ERA5_3h_1940_FGRN055_193909_202312.nc   (5.5 km runoff)
         <AMERALIK_RAW_RACMO>/RACMO2.3p2/FGRN055/BN_RACMO2.3p2_ERA5_3h_FGRN055/FGRN055_Masks.nc (5.5 km masks)
         <AMERALIK_RAW_RACMO>/FutureFresh/data/runoff/masks/mask_regions_RACMO_1km.nc       (1 km land mask)
         <AMERALIK_RAW_RACMO>/FutureFresh/data/runoff/masks/Icemask_Topo_Iceclasses_lon_lat_average_1km.nc
Out:     <AMERALIK_RACMO_OUT>/runoff.tundra.1939-2023.BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc
         (AMERALIK_RACMO_OUT defaults to <AMERALIK_RAW_RACMO>/RACMO2.3p2/FGRN055/Downscaling_GR/Monthly,
         where prep05c reads it)
Method:  tundra = land (LSM) and not ice (Promicemask = 0), at both resolutions; nearest
         neighbour on the unit sphere between the two grids (scipy cKDTree).
Memory:  all months at once need about 16 GB. AMERALIK_YEARS="2015-2020" limits the run to
         those years (used for checking); the default is all years, as originally.
Run:     python src/preprocessing/prep05a_runoff_2026-05_tundra_to_1km.py   (environment-preprocessing-racmo.yml)
Checked: output compared with the file of 2026-05-26 (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/reproject_tundra/reproject_runoff.py
(2026-05-26; the first of the two copies in that file, the one that saves): steps 1-4 and 6,
code unchanged except for paths, the optional year range and the output file name (the file
was renamed to this name after saving). The QC plots (step 5) and print-outs are left out.
"""
import os
import sys
from pathlib import Path

import numpy as np
import xarray as xr
from scipy.spatial import cKDTree

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import raw

# ------------------------------------------------------------------ #
# Paths
# ------------------------------------------------------------------ #
ext = raw("racmo")
FILE_RUNOFF_5KM   = ext / "Freshwater_in_fjords/runoff_monthlyS_FGRN055_BN_RACMO2.3p2_ERA5_3h_1940_FGRN055_193909_202312.nc"
FILE_MASK_55KM    = ext / "RACMO2.3p2/FGRN055/BN_RACMO2.3p2_ERA5_3h_FGRN055/FGRN055_Masks.nc"
FILE_MASK_1KM_LSM = ext / "FutureFresh/data/runoff/masks/mask_regions_RACMO_1km.nc"
# has Promicemask (0=no ice, 1-3=ice types) + LON/LAT at 1km
FILE_MASK_1KM_ICE = ext / "FutureFresh/data/runoff/masks/Icemask_Topo_Iceclasses_lon_lat_average_1km.nc"

SAVEFOLDER = Path(os.environ.get("AMERALIK_RACMO_OUT", ext / "RACMO2.3p2/FGRN055/Downscaling_GR/Monthly"))
SAVEFOLDER.mkdir(parents=True, exist_ok=True)
YEARS = os.environ.get("AMERALIK_YEARS")   # e.g. "2015-2020"; None = all years

# ------------------------------------------------------------------ #
# STEP 1 — 5.5km mask file
# ------------------------------------------------------------------ #
masks_55 = xr.open_dataset(FILE_MASK_55KM)
# No standalone tundra variable — derive it:
#   LSM_GR == 1  →  Greenland land (ice + tundra)
#   Promicemask == 0  →  not ice (values 1-4 are ice types)
#   Together: land cells with no ice = tundra

# ------------------------------------------------------------------ #
# STEP 2 — Load runoff and apply 5.5km tundra mask
# ------------------------------------------------------------------ #
runoff_raw = xr.open_dataset(FILE_RUNOFF_5KM)
RUNOFF_VAR = "runoff"
runoff = runoff_raw[RUNOFF_VAR]   # (time, rlat, rlon) + possibly height
if YEARS:
    y0, y1 = YEARS.split("-")
    runoff = runoff.sel(time=slice(f"{y0}-01-01", f"{y1}-12-31"))

# Drop any singleton non-time dimensions (e.g. height=1) by name.
for dim in list(runoff.dims):
    if runoff.sizes[dim] == 1 and dim != "time":
        runoff = runoff.isel({dim: 0}, drop=True)

# The mask file has a dummy time dim (1957-09-01). If left in, xarray aligns
# it against the runoff time axis → no overlap → .where() returns all NaN.
tundra_mask_55 = (
    (masks_55["LSM_GR"]== 1) & (masks_55["Promicemask"]==0)
)
# .values strips xarray coordinates → pure numpy bool → no alignment attempted
runoff_tundra = runoff.where(tundra_mask_55.values)

# ------------------------------------------------------------------ #
# STEP 3 — NaN-aware nearest-neighbour reprojection 5.5km → 1km
# ------------------------------------------------------------------ #
masks_1km_lsm = xr.open_dataset(FILE_MASK_1KM_LSM)
masks_1km_ice = xr.open_dataset(FILE_MASK_1KM_ICE)

# 5.5km source: lon/lat are 2D vars (not dimension coords) — use .values directly
lon_55 = masks_55["lon"].values.ravel()
lat_55 = masks_55["lat"].values.ravel()

# 1km target: LON/LAT are uppercase 2D vars in both files (same grid)
lon_1k = masks_1km_ice["LON"].values.ravel()   # (2700*1496,)
lat_1k = masks_1km_ice["LAT"].values.ravel()

# Remove NaN target points (ocean fill values) before querying
valid_tgt = np.isfinite(lon_1k) & np.isfinite(lat_1k)
shape_1k  = (masks_1km_ice.dims["y"], masks_1km_ice.dims["x"])  # (2700, 1496)

def ll_to_xyz(lon, lat):
    """Lon/lat (degrees) → unit-sphere xyz. Needed for correct NN at high latitudes."""
    lon_r, lat_r = np.deg2rad(lon), np.deg2rad(lat)
    return np.column_stack([
        np.cos(lat_r) * np.cos(lon_r),
        np.cos(lat_r) * np.sin(lon_r),
        np.sin(lat_r),
    ])

src_xyz = ll_to_xyz(lon_55, lat_55)
tgt_xyz = ll_to_xyz(lon_1k, lat_1k)

# Build tree only on valid (tundra) source cells — NaN-aware by construction
tundra_flat = tundra_mask_55.values.ravel()
valid_src   = np.where(tundra_flat)[0]
tree        = cKDTree(src_xyz[valid_src])

# Query all valid 1km target points at once (workers=-1 → all CPU cores)
_, nn_pos = tree.query(tgt_xyz[valid_tgt], k=1, workers=-1)
nn_src    = valid_src[nn_pos]   # indices back into the flat 5.5km array

def reproject_one_timestep(data_2d):
    """Reproject a single 2D (566, 438) array to the 1km grid (2700, 1496)."""
    src_flat         = data_2d.ravel()
    out_flat         = np.full(shape_1k[0] * shape_1k[1], np.nan, dtype=np.float32)
    out_flat[valid_tgt] = src_flat[nn_src]
    return out_flat.reshape(shape_1k)

print("Reprojecting all time steps…")
times     = runoff_tundra.time.values
out_stack = np.empty((len(times), *shape_1k), dtype=np.float32)
for i, t in enumerate(times):
    out_stack[i] = reproject_one_timestep(
        runoff_tundra.sel(time=t).values.astype(np.float32)
    )

runoff_1km = xr.DataArray(
    out_stack,
    dims=["time", "y", "x"],
    coords={
        "time": times,
        "lat":  (["y", "x"], masks_1km_ice["LAT"].values),
        "lon":  (["y", "x"], masks_1km_ice["LON"].values),
    },
    attrs=runoff.attrs,
    name=RUNOFF_VAR,
)
runoff_1km.attrs["regrid_method"] = "NaN-aware nearest-neighbour via cKDTree"

# ------------------------------------------------------------------ #
# STEP 4 — Build 1km tundra mask and apply it
# ------------------------------------------------------------------ #
# LSM from the basin-section file (0=ocean, 1=land)
# Promicemask from the ice file (0=no ice, 1-3=ice types)
# Tundra = land but not ice, same logic as at 5.5km
lsm_1km  = masks_1km_lsm["LSM"].values          # (2700, 1496)
prom_1km = masks_1km_ice["Promicemask"].values   # (2700, 1496), has time dim → squeeze
if prom_1km.ndim == 3:
    prom_1km = prom_1km.squeeze(axis=0)

tundra_1km = (lsm_1km == 1) & (prom_1km == 0)   # numpy bool (2700, 1496)
runoff_1km_masked = runoff_1km.where(tundra_1km)

# ------------------------------------------------------------------ #
# STEP 6 — Save output
# ------------------------------------------------------------------ #
OUT_PATH = SAVEFOLDER / "runoff.tundra.1939-2023.BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc"
ds_out = runoff_1km_masked.to_dataset(name=RUNOFF_VAR)
ds_out.attrs = runoff_raw.attrs
ds_out.attrs["history"] = (
    "Tundra-masked at 5.5km (LSM_GR=1 & Promicemask=0), "
    "reprojected to 1km via NaN-aware nearest-neighbour (cKDTree), "
    "then tundra-masked at 1km (LSM=1 & Promicemask=0)."
)
encoding = {RUNOFF_VAR: {"dtype": "float32", "zlib": True, "complevel": 5}}
ds_out.to_netcdf(OUT_PATH, encoding=encoding)
print(f"Saved → {OUT_PATH}")

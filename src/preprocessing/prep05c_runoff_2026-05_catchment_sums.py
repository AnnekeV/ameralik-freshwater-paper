"""prep05c_runoff_2026-05_catchment_sums.py  -  RACMO runoff on 1 km -> monthly runoff into Ameralik

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2026-05-26 (check_out_racmo.py)

Why this file exists: the model takes river runoff as one number per month. This sums the
    1 km RACMO2.3p2 runoff over the parts of the Ameralik catchment that drain ice sheet
    (GrIS), ice caps (GIC) and tundra, and converts it to m3/s. This is the newer RACMO
    version (2026-05); the paper's runs used the 2025-11 version (see prep00, prep06).
In:      <AMERALIK_RAW_RACMO>/RACMO2.3p2/FGRN055/Downscaling_GR/Monthly/
             runoff.tundra.1939-2023.*.nc   (from prep05a)
             runoff.GrIS.1990-2025.*.nc, runoff.GIC.1990-2025.*.nc   (from prep05b)
         data/interim/ameralik_region_masks.nc   catchment masks per source (from prep04)
Out:     data/processed/runoff_2026-05/racmo_ameralik_{gris,gic,tundra}_runoff_2015_2020.csv
         columns: runoff_mm_month (kg m-2 summed over km2 pixels), runoff_m3_month, runoff_m3_s, runoff_Gt_month
Run:     python src/preprocessing/prep05c_runoff_2026-05_catchment_sums.py   (environment-preprocessing-racmo.yml)
Checked: output compared with the CSVs of 2026-05-26 (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/runoff_past/check_out_racmo.py
(commit cc1df0b, 2026-05-26): the loading, combining, masking and summing, code unchanged
except for paths. Left out: the Nuup Kangerlua catchment, the plots, the progress bar.
"""

import os
import sys
from pathlib import Path

import numpy as np
import pandas as pd
import xarray as xr

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import DATA, raw

# ------------------------------------------------------------------ #
# Paths
# ------------------------------------------------------------------ #
_MONTHLY = raw("racmo") / "RACMO2.3p2/FGRN055/Downscaling_GR/Monthly"
_STEM    = "BN_RACMO2.3p2_ERA5_3h_FGRN055.1km.MM.nc"

path_runoff_tundra = _MONTHLY / f"runoff.tundra.1939-2023.{_STEM}"
path_runoff_gris   = _MONTHLY / f"runoff.GrIS.1990-2025.{_STEM}"
path_runoff_gic    = _MONTHLY / f"runoff.GIC.1990-2025.{_STEM}"

path_mask_ameralik = DATA / "interim" / "ameralik_region_masks.nc"

csv_dir = DATA / "processed" / "runoff_2026-05"
csv_dir.mkdir(parents=True, exist_ok=True)

TIME_SLICE = slice("2015-01-01", "2020-12-31")


# ------------------------------------------------------------------ #
# Load and combine all three runoff sources
# ------------------------------------------------------------------ #
def open_nc(path):
    """Try netcdf4 → h5netcdf → scipy until one works."""
    for engine in ["netcdf4", "h5netcdf", "scipy"]:
        try:
            ds = xr.open_dataset(path, engine=engine)
            print(f"  Opened {os.path.basename(path)} [{engine}]")
            return ds
        except Exception:
            pass
    raise OSError(f"Could not open {path} with any engine.")


print("Loading runoff files…")
ds_tundra = open_nc(path_runoff_tundra)   # var: "runoff"
ds_gris   = open_nc(path_runoff_gris)
ds_gic    = open_nc(path_runoff_gic)
# Rename all variables to "runoff" so they can be added cleanly

ds_gris = ds_gris.rename({"runoffcorr": "runoff"})
ds_gic = ds_gic.rename({"runoffcorr": "runoff"})

# Cut to analysis period first — keeps memory footprint small
ds_tundra = ds_tundra.sel(time=TIME_SLICE)
ds_gris = ds_gris.sel(time=TIME_SLICE)
ds_gic = ds_gic.sel(time=TIME_SLICE)

# Combine pixel-wise: each source has NaN where the others have data,
# so fillna(0) + addition never double-counts any pixel.
# NaN is restored where ALL sources were NaN (ocean / outside domain).
sources = [s for s in [ds_tundra, ds_gris, ds_gic] if s is not None]
combined = sources[0]["runoff"].fillna(0)
for s in sources[1:]:
    combined = combined + s["runoff"].fillna(0)

all_nan = sources[0]["runoff"].isnull()
for s in sources[1:]:
    all_nan = all_nan & s["runoff"].isnull()
combined = combined.where(~all_nan)

ds_subset = combined.to_dataset(name="runoff")
print(f"ds_subset: {dict(ds_subset.dims)}  sources: {len(sources)}")


# ------------------------------------------------------------------ #
# Build time-step duration array (seconds & days per month)
# ------------------------------------------------------------------ #
time_idx   = ds_subset.time.to_index()
start      = time_idx.to_period('M').to_timestamp()
end        = (time_idx.to_period('M') + 1).to_timestamp()
seconds_np = (end - start).total_seconds().values

seconds_in_month = xr.DataArray(seconds_np, coords={'time': ds_subset.time}, dims='time')
days_in_month    = seconds_in_month / (24 * 3600)

# Unit conversion factors  (runoff is in kg m⁻² / month ≈ mm w.e. / month)
mm_we_km2_to_m3 = 1e3        # kg m⁻² × km²  →  m³
mm_we_km2_to_Gt = 1e3 * 1e-9 # kg m⁻² × km²  →  Gt


# ------------------------------------------------------------------ #
# Load & align region masks
# ------------------------------------------------------------------ #
def load_and_align_masks(mask_path, ds_ref):
    """Load a region-mask NetCDF and align its x/y coords to the 1km runoff grid."""
    masks = xr.open_dataset(mask_path, engine='netcdf4').squeeze()
    masks['x'] = ds_ref['x']
    masks['y'] = ds_ref['y']
    return masks

masks_am = load_and_align_masks(path_mask_ameralik, ds_subset)
print("Ameralik mask variables:", list(masks_am.data_vars))


# ------------------------------------------------------------------ #
# Compute masked runoff for the Ameralik catchment
# ------------------------------------------------------------------ #
def masked_runoff_dataset(ds_runoff, mask_da, seconds_in_month,
                          mm_we_km2_to_m3, mm_we_km2_to_Gt):
    """
    Apply a boolean mask, sum spatially, return Dataset with multiple units.
    Returns None if ds_runoff is None.
    """
    if ds_runoff is None:
        return None
    mask_broadcast = mask_da.broadcast_like(ds_runoff["runoff"].isel(time=0))
    monthly_sum    = ds_runoff["runoff"].where(mask_broadcast == 1).sum(dim=["y", "x"])
    return xr.Dataset({
        'runoff_mm_month': monthly_sum,
        'runoff_m3_month': monthly_sum * mm_we_km2_to_m3,
        'runoff_m3_s':     monthly_sum * mm_we_km2_to_m3 / seconds_in_month,
        'runoff_Gt_month': monthly_sum * mm_we_km2_to_Gt,
    }, coords=monthly_sum.coords)


ds_am_gris   = masked_runoff_dataset(ds_subset, masks_am['Ameralik_GrIS'],   seconds_in_month, mm_we_km2_to_m3, mm_we_km2_to_Gt)
ds_am_gic    = masked_runoff_dataset(ds_subset, masks_am['Ameralik_GIC'],    seconds_in_month, mm_we_km2_to_m3, mm_we_km2_to_Gt)
ds_am_tundra = masked_runoff_dataset(ds_subset, masks_am['Ameralik_Tundra'], seconds_in_month, mm_we_km2_to_m3, mm_we_km2_to_Gt)

# ------------------------------------------------------------------ #
# Save
# ------------------------------------------------------------------ #
ds_am_gris.to_dataframe().to_csv(  csv_dir / "racmo_ameralik_gris_runoff_2015_2020.csv")
ds_am_gic.to_dataframe().to_csv(   csv_dir / "racmo_ameralik_gic_runoff_2015_2020.csv")
ds_am_tundra.to_dataframe().to_csv(csv_dir / "racmo_ameralik_tundra_runoff_2015_2020.csv")
print(f"Wrote 3 CSVs to {csv_dir}")

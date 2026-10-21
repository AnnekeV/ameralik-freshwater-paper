# Preprocessing: from raw data to the model inputs

The scripts run in the order of their numbers. Each one starts with a header saying why it exists, what goes in and out, how to run it, and what it was checked against.

You only need these to rebuild the model inputs from the raw third-party data. To make the figures, the archived inputs in `data/` are enough (see the main README).

| Step | Script | Why it exists | Makes | Checked against the file the paper used |
|---|---|---|---|---|
| 0 | `prep00_runoff_used_in_runs.m` | The runoff CSVs the paper's runs used were overwritten; this recovers their monthly total from the archived runs | `data/processed/runoff_2025-11/racmo_ameralik_total_runoff_2018_2019.csv` | rebuilt forcing identical to the runs |
| 1 | `prep01_shelf_profiles_gf3.py` | Shelf profiles outside the sill (station GF3) are the model's boundary forcing | `data/interim/CTDs/*.csv`, `GF3_2018_2019.nc` | identical |
| 2 | `prep02_fjord_profiles_am5_clean.py` | Removes duplicate and rejected casts from the AM5 record | `data/interim/AM5_no_duplicates.csv` | identical |
| 3 | `prep03_fjord_profiles_am5.m` | AM5 profiles on a 1 m grid: model start profile, and the observations every figure compares with | `data/interim/Ameralik_AM5.mat` | identical |
| 4 | `prep04_catchment_masks.py` | Which 1 km RACMO cells drain into Ameralik, per source | `data/interim/ameralik_region_masks.nc` | identical |
| 5a | `prep05a_runoff_2026-05_tundra_to_1km.py` | Puts RACMO tundra runoff (5.5 km) on the 1 km grid | 1 km tundra runoff (on the RACMO disk) | see its commit |
| 5b | `prep05b_runoff_2026-05_ice_sheet_and_caps.py` | Joins the yearly 1 km RACMO files and splits ice sheet / ice caps | 1 km GrIS and GIC runoff (on the RACMO disk) | see its commit |
| 5c | `prep05c_runoff_2026-05_catchment_sums.py` | Monthly runoff into Ameralik per source, newer RACMO version | `data/processed/runoff_2026-05/*.csv` | identical |

Environments:
- Steps 1–2: `environment-preprocessing-ctd.yml`.
- Steps 4–5: `environment-preprocessing-racmo.yml`.
- Steps 0 and 3: MATLAB with GSW.

Where the raw data is found (environment variables; the defaults are AV's machine):
- `AMERALIK_RAW_OBS`: CTD casts and station lists.
- `AMERALIK_RAW_RACMO`: RACMO2.3p2 files.
- `AMERALIK_CATCHMENTS`: catchment outlines.

`data/raw/README.md` says where each comes from.

**Not reproduced:** the split by source (ice sheet, ice caps, tundra) of the 2025-11 runoff that the paper's runs used. The RACMO files of November 2025 are no longer available; only the total is recovered (step 0).

# Preprocessing: from raw data to the model inputs

The scripts run in the order of their numbers. Each one starts with a header saying why it exists, what goes in and out, how to run it, and what it was checked against.

You only need these to rebuild the model inputs from the raw third-party data. To make the figures, the archived inputs in `data/` are enough (see the main README).

| Step | Script | Why it exists | Makes | Checked against the file the paper used |
|---|---|---|---|---|
| 0 | `prep00_runoff_used_in_runs.m` | The runoff CSVs the paper's runs used were overwritten; this recovers their monthly total from the archived runs | `data/processed/runoff_2025-11/racmo_ameralik_total_runoff_2018_2019.csv` | rebuilt forcing identical to the runs |
| 1 | `prep01_shelf_profiles_gf3.py` | Shelf profiles outside the sill (station GF3) are the model's boundary forcing | `data/interim/CTDs/*.csv`, `GF3_2018_2019.nc` | identical |
| 2 | `prep02_fjord_profiles_am5_clean.py` | Removes duplicate and rejected casts from the AM5 record | `data/interim/AM5_no_duplicates.csv` | identical |
| 3 | `prep03_fjord_profiles_am5.m` | AM5 profiles on a 1 m grid: model start profile, and the observations every figure compares with | `data/interim/Ameralik_AM5.mat` | identical |
| 4 | `prep04_air_temperature_dmi.m` | The raw DMI station file is not in the Zenodo record; this writes the 2018–2019 air temperature the model and Fig. 3 need | `data/processed/dmi_4250_nuuk_air_temperature_2018_2019.csv` | identical to the forcing of all six runs (checked before writing) |

**Runoff per catchment** (`data/processed/runoff_2026-05/*.csv`) was made outside this repository: 1 km RACMO2.3p2 runoff of the ice sheet and ice caps, plus tundra runoff regridded from 5.5 km, summed per month over the Ameralik catchment (outlines in the Zenodo record, `data/external/catchments/`) and converted to m³ s⁻¹. The CSVs are archived as is; Fig. 3 and `make model RUNOFF=2026-05` read them directly.

Environments:
- Steps 1–2: `environment-preprocessing-ctd.yml`.
- Steps 0, 3 and 4: MATLAB with GSW.

Where the raw data is found: `AMERALIK_RAW_OBS` (CTD casts and station lists), default `data/raw/obs`.

`data/raw/README.md` says where each comes from.

**Not reproduced:** the split by source (ice sheet, ice caps, tundra) of the 2025-11 runoff that the paper's runs used. The RACMO files of November 2025 are no longer available; only the total is recovered (step 0).

# Raw data (not included)

The files in `data/interim` and `data/processed` were made from these raw data sets by the scripts in `src/preprocessing/`, except the runoff per catchment, which was made outside this repository. The raw data is not redistributed here; get it from the original source. The last column says how the scripts find it.

| Raw data | Source | Becomes (script) | Where the scripts look |
|---|---|---|---|
| GF3 CTD casts 2018–2019 (Seabird .cnv) and station lists | Greenland Ecosystem Monitoring, MarineBasis Nuuk | `interim/CTDs/*.csv`, `GF3_2018_2019.nc` (prep01) | `AMERALIK_RAW_OBS` (folder with `CTD/2018`, `CTD/2019`) |
| AM5 CTD casts 2013–2022 (`DataAM5-1.csv`) | Greenland Ecosystem Monitoring / GCRC | `interim/Ameralik_AM5.mat` (prep02, prep03) | this folder (`data/raw/`) |
| Ameralik catchment outlines (ice basin, tundra basin), drawn in QGIS | this study; ice basins after Mankoff et al. (2020) | `processed/runoff_2026-05/*.csv` (outside this repo); the outlines are in the Zenodo record, `external/catchments/` | – |
| RACMO2.3p2 runoff, 5.5 km and 1 km, with masks | IMAU, Utrecht University (Noël et al.) | `processed/runoff_2026-05/*.csv` (outside this repo) | – |
| DMI station 4250 (Nuuk) air temperature (`425000.csv`, `symbols_dmi.csv`) | Danish Meteorological Institute | `processed/dmi_4250_nuuk_air_temperature_2018_2019.csv` (prep04); optional: if `external/DMI/425000.csv` exists, the code reads it directly | `<data>/external/DMI/` |

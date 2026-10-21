# Raw data (not included)

The files in `data/interim` and `data/processed` were made from these raw data sets.
They are not redistributed here; get them from the original source.

| Raw data | Source | Became |
|---|---|---|
| GF3 CTD casts 2018–2019 (Seabird .cnv) | Greenland Ecosystem Monitoring, MarineBasis Nuuk | `interim/CTDs/*.csv`, `interim/CTDs/GF3_2018_2019.nc` |
| AM5 CTD casts 2013–2022 | Greenland Ecosystem Monitoring / GCRC | `interim/Ameralik_AM5.mat` |
| RACMO2.3p2 monthly runoff, 5.5 km and 1 km | IMAU, Utrecht University (Noël et al.) | `processed/racmo_ameralik_*_runoff_2015_2020.csv` |
| Ice and tundra catchments | Mankoff et al. (2020) | (used for the runoff) |
| DMI station 4250 (Nuuk) | Danish Meteorological Institute | `external/DMI/425000.csv` (used as is) |

The scripts that do these steps will be in `src/preprocessing/`.

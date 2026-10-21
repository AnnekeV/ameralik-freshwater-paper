# Ameralik fjord freshwater: code and figures

Code to reproduce the figures and the numbers in

> Vries, A., et al. *Seasonal freshwater dynamics in a Greenlandic land-terminating glacial fjord revealed by observations paired with a reduced-physics model.* Submitted to JGR: Oceans.
> <!-- TODO: DOI once published -->

The fjord model is **FjordRPM** (Slater et al., 2025), included here as a git submodule at the exact version used (see [Model version](#model-version)).
The data and model output are not stored in git; they are archived on Zenodo (see [Data](#data)).

## Quick start

```bash
git clone --recurse-submodules <this repository>
cd ameralik-freshwater-paper
# 1. download the Zenodo archive and unpack it so that data/ and models/ are filled (see Data)
# 2. Python environment for the Python figures
conda env create -f environment.yml && conda activate ameralik-paper
# 3. all figures -> reports/figures/
make figures            # needs MATLAB (R2025b used) for the model figures
```

Other targets: `make checks` (numbers quoted in the text, written to `reports/checks/`) and `make model` (re-run the six model runs; about 20 s each).

MATLAB also needs the [GSW (TEOS-10) toolbox](https://www.teos-10.org), version 3.06: put it in `external/gsw` or point the environment variable `GSW_DIR` to it.

## Figures

Scripts in `src/figures/` and outputs in `reports/figures/` start with the printed figure number, so both folders sort in paper order.

| Figure | Shows | Script (`src/figures/`) | Output (`reports/figures/`) | Model runs | Observations |
|---|---|---|---|---|---|
| 1 | Map of the area | made by hand (QGIS / QGreenland) | `fig01_map.pdf` (in git) | – | – |
| 2 | Model schematic | made by hand (Illustrator) | `fig02_model_schematic.pdf` (in git) | – | – |
| 3 | Model forcing | `fig03_forcing.py` | `fig03_forcing.png` | – | GF3 shelf CTD, DMI air temperature, RACMO runoff |
| 4 | Freshwater content per depth range | `fig04_fw_content.m` | `fig04_fw_content.pdf` | Kb 1e-4, 1e-3 | AM5 |
| 5 | Temperature and salinity time series | `fig05_ts_timeseries.m` | `fig05_ts_timeseries.pdf` | Kb 1e-3 | AM5 |
| 6 | Density, deep | `fig06_figS2_S4_density.m` | `fig06_density_deep_Kb1e-03.pdf`, finished by hand → `fig06_density_deep_final.png` (in git) | Kb 1e-3 | AM5 |
| 7 | Cumulative freshwater budget | `fig07_fig08_figS5_fw_budget.m` | `fig07_fw_budget_cumulative.pdf` | Kb 1e-4, 1e-3 | – |
| 8 | Monthly freshwater shelf export (net) | `fig07_fig08_figS5_fw_budget.m` | `fig08_fw_shelf_export_monthly_net.pdf` | Kb 1e-4, 1e-3 | – |
| 9 | Model skill per depth range | `fig09_skill_metrics.m` | `fig09_skill_metrics.pdf` | 5 runs | AM5 |
| 10 | Conceptual seasonal cycle | `fig10_conceptual.py` (joins 4 hand-drawn panels) | `fig10_conceptual.pdf` | – | – |
| S1 | Winter sea ice, satellite | `figS1_satellite_winter.py` | `figS1_satellite_winter.jpg` | – | Sentinel-2 |
| S2 | Density, upper 50 m | `fig06_figS2_S4_density.m` | `figS2_density_50m_Kb1e-03.pdf` | Kb 1e-3 | AM5 |
| S3 | Density, upper 50 m | `fig06_figS2_S4_density.m` | `figS3_density_50m_Kb1e-04.pdf` | Kb 1e-4 | AM5 |
| S4 | Density, deep | `fig06_figS2_S4_density.m` | `figS4_density_deep_Kb1e-04.pdf` | Kb 1e-4 | AM5 |
| S5 | Monthly shelf export, components | `fig07_fig08_figS5_fw_budget.m` | `figS5_fw_shelf_export_monthly_components.pdf` | Kb 1e-4, 1e-3 | – |
| S6 | Profiles, summer 2018 | `figS6_figS7_summer_profiles.m` (`SUMMER_YEAR = 2018`) | `figS6_summer_profiles_2018.png` | Kb 1e-4, 1e-3 | AM5 |
| S7 | Profiles, summer 2019 | `figS6_figS7_summer_profiles.m` (`SUMMER_YEAR = 2019`) | `figS7_summer_profiles_2019.png` | Kb 1e-4, 1e-3 | AM5 |

"Kb 1e-3" means the run `models/ameralik_combined_Kb1e-03_C01e+05.mat` (vertical mixing Kb = 1e-3 m² s⁻¹, shelf exchange C0 = 1e5 s); C0 = 1e5 unless stated otherwise.
"AM5" is `data/interim/Ameralik_AM5.mat`, the CTD observations at mid-fjord station AM5, which the paper uses for every model–observation comparison and for the initial profile.
Figures that the scripts also make but the paper does not use go to `reports/figures/extra/`.

## How the pieces fit together

```
data/  (Zenodo)                                     src/model/run_ameralik_sweep.m
  interim/CTDs/*.csv   26 GF3 shelf profiles ─┐       + parameters_ameralik.m
  interim/Ameralik_AM5.mat  start profile ────┤       + external/fjordrpm (model)
  processed/racmo_*_2015_2020.csv  runoff ────┼──►    = 6 runs: Kb {1e-5,1e-4,1e-3} × C0 {1e4,1e5}
  external/DMI/425000.csv  air temperature ───┘            │
                                                           ▼
                                                    models/ameralik_combined_*.mat  (Zenodo)
                                                           │
           src/figures/*.m  +  src/helpers/  ◄─────────────┤  (+ AM5 observations)
           src/checks/*.m                    ◄─────────────┘
                 │
                 ▼
           reports/figures/, reports/checks/
```

## Repository layout

The layout follows [Cookiecutter Data Science](https://cookiecutter-data-science.drivendata.org/).

```
data/            not in git; from Zenodo
  external/      third-party files as used: DMI station data, Sentinel-2 images, Fig. 10 panels
  interim/       Ameralik_AM5.mat (AM5 observations), CTDs/ (GF3 shelf profiles)
  processed/     RACMO runoff per source (ice sheet, ice caps, tundra), 2015–2020
  raw/           (empty) where the raw data comes from: see data/raw/README.md
models/          not in git; the six model runs (from Zenodo, or `make model`)
external/        fjordrpm (git submodule); gsw (you add it)
src/
  paths.m, paths.py   where data, model runs and outputs are (see below)
  model/         the parameter sweep that made the model runs
  figures/       one script per figure (group), numbered like the paper
  helpers/       shared functions (density, colours, budget, plotting)
  checks/        scripts that recompute numbers quoted in the text
reports/
  figures/       output figures (the hand-made ones are in git)
  checks/        output of src/checks (in git)
make_all_figures.m, Makefile, environment.yml
```

**Paths.** No script contains a machine-specific path. `src/paths.m` and `src/paths.py` look for the data in `$AMERALIK_DATA`, then `./data`; for the model runs in `$AMERALIK_MODELS`, then `./models`. If something is missing they stop with a message saying where to get it.

## Model version

`external/fjordrpm` is the fork [AnnekeV/fjordrpm_Ameralik](https://github.com/AnnekeV/fjordrpm_Ameralik), tag `ameralik-paper-v1`.
It is upstream [fjord-mix/fjordrpm](https://github.com/fjord-mix/fjordrpm) (`main`, after v1.0) plus these changes in `simulation_code/`. The paper's results depend on them:

- `get_mixing_fluxes.m`: the Richardson-number mixing term is applied for `Ri >= 0` (upstream: `Ri > 0`). Because negative Ri is set to 0 first, statically unstable interfaces get the full K0 + Kb.
- `bin_forcings.m`, `bin_shelf_profiles.m`: depths are sorted before interpolation (the GF3 profiles are stored from bottom to top).
- A passive tracer and extra output (`s.t`, `s.Ri`), which do not affect temperature or salinity.

Note: `run_ameralik_sweep.m` passes `'nearest'` as interpolation method to `bin_shelf_profiles`, but that function always interpolates with `pchip` (nearest-neighbour only outside the measured depth range). The paper runs therefore used `pchip`.

## Data

<!-- TODO: Zenodo DOI once uploaded -->
Zenodo archive: *to be added*. It contains `data/` and `models/` as used here (about 75 MB).

Third-party data, cite the original source:

| Data | Source |
|---|---|
| GF3 shelf CTD profiles | Greenland Ecosystem Monitoring, MarineBasis Nuuk |
| AM5 fjord CTD profiles | Greenland Ecosystem Monitoring / Greenland Climate Research Centre |
| Air temperature, Nuuk (station 4250) | Danish Meteorological Institute |
| Runoff | RACMO2.3p2, 1 km (Noël et al.); catchments from Mankoff et al. (2020) |
| Satellite images (Fig. S1) | Copernicus Sentinel-2 L2A, via Sentinel Hub |

How the files in `data/interim` and `data/processed` were made from the raw data is described in `src/preprocessing/README.md` (scripts to follow).

## Known limitations

- **Re-running the model does not yet reproduce the archived runs.** The runs were made on 2026-05-19 with RACMO runoff CSVs that were overwritten on 2026-05-26. The CSVs here are the newer ones: the runoff forcing in the archived runs (`f_run.Qr`) is about 4% larger in total (4–7% more in summer, about 6% less in winter). Everything else in the forcing is identical. The figures and checks use the archived runs and are not affected; Fig. 3 (panel d) shows the newer CSVs. <!-- TODO: recover the 2026-05-19 CSVs (OneDrive version history), or decide which runoff the paper uses -->
- Fig. 6 was finished by hand in Illustrator; the script makes the version before that edit.
- Figs. 1, 2 and the four panels of Fig. 10 are drawn by hand.

## License

<!-- TODO: choose (FjordRPM is BSD-3-Clause) -->

# Ameralik fjord freshwater: code and figures

Code to reproduce the figures in

> Vries, A., et al. *Seasonal freshwater dynamics in a Greenlandic land-terminating glacial fjord revealed by observations paired with a reduced-physics model.* Submitted to JGR: Oceans.

## About this project

This project aims to better understand the freshwater dynamics of Ameralik, a fjord in southwest Greenland with a land-terminating glacier.

**Approach**
- We reproduce the observed seasonal cycles of temperature, salinity, density and freshwater content at specific depths with the reduced-physics fjord model FjordRPM.
- We then calculate a freshwater budget and analyse import and export.

**Forcing**
- RACMO runoff;
- the GF3 shelf profiles, outside the Ameralik sill;
- air temperature at Nuuk.

**Mixing tests:** we tested different vertical mixing coefficients (Kb = 10⁻⁵, 10⁻⁴, 10⁻³ m² s⁻¹) and shelf-exchange strengths (C0 = 10⁴, 10⁵ s).

```mermaid
flowchart LR
    subgraph RAW["Raw data (third party)"]
        R1["GF3 shelf CTD casts"]
        R2["AM5 fjord CTD casts"]
        R3["RACMO2.3p2 runoff"]
        R4["DMI air temperature"]
    end
    subgraph PREP["Preprocessing (src/preprocessing)"]
        P1["prep01 shelf profiles"]
        P2["prep02-03 AM5 profiles"]
        P3["runoff per catchment (made outside this repo)"]
    end
    subgraph IN["Model inputs (data/, Zenodo)"]
        I1["shelf forcing"]
        I2["AM5 observations + start profile"]
        I3["monthly runoff"]
        I4["hourly air temperature"]
    end
    M["FjordRPM sweep (src/model)<br/>Kb × C0 = 6 runs"]
    O["model runs (models/, Zenodo)"]
    F["figures"]
    R1 --> P1 --> I1
    R2 --> P2 --> I2
    R3 --> P3 --> I3
    R4 --> I4
    I1 & I2 & I3 & I4 --> M --> F
    I2 --> F
    classDef raw fill:#eceff1,stroke:#90a4ae
    classDef prep fill:#e3f2fd,stroke:#64b5f6
    classDef inp fill:#e8f5e9,stroke:#81c784
    classDef mod fill:#fff3e0,stroke:#ffb74d
    classDef fig fill:#fce4ec,stroke:#f06292
    class R1,R2,R3,R4 raw
    class P1,P2,P3 prep
    class I1,I2,I3,I4 inp
    class M,O mod
    class F fig
```

## Quick start

```bash
git clone --recurse-submodules https://github.com/AnnekeV/ameralik-freshwater-paper.git
cd ameralik-freshwater-paper
# 1. download the Zenodo archive and unpack it so that data/ and models/ are filled (see Data)
# 2. Python environment for the Python figures
conda env create -f environment.yml && conda activate ameralik-paper
# 3. all figures -> reports/figures/
make figures            # needs MATLAB for the model figures (see below)
make fig04              # or one figure at a time (targets in the Figures table)
```

- **MATLAB.** Tested with R2025b and R2026a; other recent versions should also work. If `matlab` is not on your PATH (usual on macOS), give its location, e.g. `make figures MATLAB=/Applications/MATLAB_R2025b.app/bin/matlab`.

- `make model` re-runs the six model runs (about 20 s each) into `models/`. With the FjordRPM version in `external/fjordrpm` they are close to, but not identical with, the archived runs (see Model version).
- **GSW.** MATLAB also needs the [GSW (TEOS-10) toolbox](https://www.teos-10.org), version 3.06 (tested with 3.06.12). Use the folder that contains the `gsw_*.m` files and the `library/` subfolder (in some downloads this is the `Toolbox/` subfolder). Either copy that folder to `external/gsw` (ignored by git), or point `GSW_DIR` to it, e.g. `GSW_DIR=~/Documents/MATLAB/gsw/Toolbox make figures`.

## Repository layout

The layout follows [Cookiecutter Data Science](https://cookiecutter-data-science.drivendata.org/). Figure scripts and figures start with the printed figure number, so the folders sort in paper order.

```
data/            not in git; from Zenodo
  external/      files used as they are: catchment outlines, Fig. 10 panels (raw DMI station data optional, see Data)
  interim/       Ameralik_AM5.mat (AM5 observations), CTDs/ (GF3 shelf profiles), catchment masks
  processed/     monthly runoff into Ameralik: runoff_2025-11/ (used by the paper), runoff_2026-05/
  raw/           (empty) where the raw data comes from: see data/raw/README.md
models/          not in git; the six model runs (from Zenodo, or `make model`)
external/        fjordrpm (git submodule); gsw (you add it)
src/
  paths.m, paths.py   where data, model runs and outputs are
  preprocessing/ raw data -> model inputs, numbered in run order (see its README)
  model/         the parameter sweep that made the model runs
  figures/       one script per figure (group), numbered like the paper
  helpers/       shared functions (density, colours, budget, plotting)
reports/
  figures/       output figures (only the small hand-made Fig. 2 is in git)
make_all_figures.m, Makefile, environment*.yml
```

**Paths.** No script contains a machine-specific path. Everything is found through an environment variable, or else inside this repository:

| What | Environment variable (or `make` variable) | Default | Checked by |
|---|---|---|---|
| data | `AMERALIK_DATA` (`DATA=`) | `./data` | `interim/Ameralik_AM5.mat` exists |
| model runs | `AMERALIK_MODELS` (`MODELS=`) | `./models` | warning if no `ameralik_combined_*.mat` |
| figure output | `AMERALIK_FIGURES` | `./reports/figures` | created if missing |
| GSW toolbox | `GSW_DIR` | `./external/gsw` | `gsw_SA_from_SP.m` exists |
| MATLAB | `MATLAB=` (make only) | `matlab` | |
| raw CTD data, preprocessing only | `AMERALIK_RAW_OBS` | `data/raw/obs` | folder exists |

If something is missing, `src/paths.m` and `src/paths.py` stop with a message saying where to get it. `make -k figures` keeps going with the MATLAB figures if Fig. 3 fails. Extra MATLAB commands can be run before each script with `MATLAB_PRE`, e.g. `make figures MATLAB_PRE="set(groot,'DefaultFigureVisible','off');"`.

## Model version

`external/fjordrpm` is [fjord-mix/fjordrpm](https://github.com/fjord-mix/fjordrpm) at commit `0571ce6` (`main`, 2025-12-09): after the surface-forcing merge (pull request #47) and before the tracer work. This is a placeholder until the next FjordRPM release, which will include surface forcing but no tracers; the submodule will then point to that release tag. <!-- TODO (AV): re-pin to the release tag when published -->

**The archived model runs were made with an earlier version**, a fork of FjordRPM (`AnnekeV/fjordrpm_Ameralik`, commit `1f93473`, not published). It differed from upstream in `simulation_code/`:

- `get_mixing_fluxes.m`: the Richardson-number mixing term is applied for `Ri >= 0` (upstream, also at `0571ce6`: `Ri > 0`). Because negative Ri is set to 0 first, statically unstable interfaces get the full K0 + Kb.
- `bin_forcings.m`, `bin_shelf_profiles.m`: depths are sorted before interpolation (upstream now does this too).
- A passive tracer and extra output (`s.t`, `s.Ri`), which do not affect temperature or salinity.

The figures use FjordRPM only for `plotting_code/cmocean.m`, so they do not depend on the model version. `make model` runs with `0571ce6`, but its runs are not identical to the archived ones: small differences for Kb = 10⁻⁴ and 10⁻³ m² s⁻¹, larger for Kb = 10⁻⁵ m² s⁻¹. The figures and numbers in the paper use the archived runs.

Note: the paper runs passed `'nearest'` as a fifth argument to the fork's `bin_shelf_profiles`, which ignored it: it always interpolated with `pchip` (nearest-neighbour only outside the measured depth range), as upstream does. The sweep now calls it with four arguments; with `0571ce6` this gives exactly the initial state (`a.T0`, `a.S0`) of all six archived runs.

## Data

<!-- TODO: Zenodo DOI once uploaded -->
Zenodo archive: *to be added*. It contains `data/` and `models/` as used here; of the DMI station data only the processed air temperature (below).

**DMI air temperature.** Fig. 3 and `make model` use the hourly air temperature of DMI station 4250 (Nuuk). The archive holds the 2018–2019 subset, `data/processed/dmi_4250_nuuk_air_temperature_2018_2019.csv`, made from the raw station file by `src/preprocessing/prep04_air_temperature_dmi.m` and identical to the forcing of the archived runs. If the raw files `425000.csv` and `symbols_dmi.csv` are in `data/external/DMI/` (from the Danish Meteorological Institute), the code uses those instead; both give the same numbers. <!-- TODO (AV): exact DMI download route / URL and access date; check DMI terms for redistributing the subset -->

**Runoff: two RACMO versions.**
- The paper's runs used runoff made in November 2025 (`runoff_2025-11`). It is the default; with the FjordRPM fork the paper used, re-running the model with it gave the archived runs exactly (see Model version).
- Those CSVs were later replaced by a newer RACMO version (`runoff_2026-05`), which gives about 4% less runoff (summer lower, winter higher).
- Try the newer version with `make model RUNOFF=2026-05` and then `make figures-matlab RUNOFF=2026-05`. The output goes to `models/runoff_2026-05/` and `reports/figures/runoff_2026-05/`.
- Of the 2025-11 version only the monthly total survives; it is recovered from the runs by `src/preprocessing/prep00_runoff_used_in_runs.m`.

**From raw data to model inputs:** `src/preprocessing/` (see its README) covers the CTD inputs and the recovery of the 2025-11 runoff; each step reproduces the archived input exactly. The runoff per catchment (`runoff_2026-05/`) was made from RACMO2.3p2 outside this repository and is archived as is.

Third-party data, cite the original source:

| Data | Source |
|---|---|
| GF3 shelf CTD profiles | Greenland Ecosystem Monitoring, MarineBasis Nuuk |
| AM5 fjord CTD profiles | Greenland Ecosystem Monitoring / Greenland Climate Research Centre |
| Air temperature, Nuuk (station 4250) | Danish Meteorological Institute |
| Runoff | RACMO2.3p2, 1 km (Noël et al.); catchments after Mankoff et al. (2020) |
| Satellite images (Fig. S1) | Copernicus Sentinel-2 L2A, via Sentinel Hub |

## Figures

| Figure | What it shows | How to reproduce |
|---|---|---|
| 3 | Model forcing: shelf T and S, air temperature, runoff | `make fig03` → `fig03_forcing.png` (`fig03_forcing.py`) |
| 4 | Freshwater content per depth range, model vs AM5 | `make fig04` → `fig04_fw_content.pdf` |
| 5 | Temperature and salinity at fixed depths, model vs AM5 | `make fig05` → `fig05_ts_timeseries.pdf` |
| 7 | Cumulative freshwater budget, 0–50 and 50–200 m | `make fig07` → `fig07_fw_budget_cumulative.pdf` (`fig07_fig08_figS5_fw_budget.m`) |
| 8 | Monthly net freshwater export to the shelf | `make fig07` → `fig08_fw_shelf_export_monthly_net.pdf` |
| 9 | Model skill (r, RMSE, bias) per depth range and run | `make fig09` → `fig09_skill_metrics.pdf` |
| S2 | T and S profiles, summer 2018 | `make figS6` → `figS6_summer_profiles_2018.png` (`figS6_figS7_summer_profiles.m`) |
| S3 | T and S profiles, summer 2019 | `make figS7` → `figS7_summer_profiles_2019.png` |
| S4 | Monthly shelf import and export | `make fig07` → `figS5_fw_shelf_export_monthly_components.pdf` |
| S5 | Density, upper 50 m, Kb = 10⁻³ | `make fig06` → `figS2_density_50m_Kb1e-03.pdf` (`fig06_figS2_S4_density.m`) |
| S6 | Density, upper 50 m, Kb = 10⁻⁴ | `make fig06` → `figS3_density_50m_Kb1e-04.pdf` |
| S7 | Density, full depth, Kb = 10⁻⁴ | `make fig06` → `figS4_density_deep_Kb1e-04.pdf` |

`make` targets and output files are named after the scripts, which keep the old supplement numbers; the first column is the number in the paper. `make figures` makes all of them.

Not reproducible from code: Fig. 1 (map made in QGIS), Fig. 2 (schematic drawn in Illustrator), Fig. 6 (finished by hand in Illustrator from `fig06_density_deep_Kb1e-03.pdf`), Fig. 10 (conceptual seasonal cycle, four hand-drawn panels), and Fig. S1 (two Sentinel-2 images, 10 March 2018 and 2 March 2019, placed side by side). Fig. 2 is in `reports/figures/`; the finished Figs. 1, 6 and S1 are in the Zenodo archive (large images are kept out of git).




## To do

<!-- TODO before publishing -->
- Paper citation and DOI.
- Zenodo DOI for `data/` and `models/`.

## Licence

The code in this repository is under the BSD 3-Clause licence (`LICENSE`), the same as FjordRPM. The data and model runs in the Zenodo record have their own licence (stated there); third-party data keep the terms of their source (see Data).

## Known limitations

- The 2025-11 runoff is available only as a monthly total, so Fig. 3 (panel d) shows the 2026-05 runoff by source, not the runoff the model used.

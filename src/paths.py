"""Locations of data, model runs and outputs for the Python scripts.

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2026-11-30

Same rules as src/paths.m. No machine-specific paths: everything is either an
environment variable or a folder inside this repository.

  data     AMERALIK_DATA     -> <repo>/data      (must contain interim/Ameralik_AM5.mat)
  figures  AMERALIK_FIGURES  -> <repo>/reports/figures
  raw data (preprocessing only): AMERALIK_RAW_OBS, AMERALIK_RAW_RACMO -> <data>/raw/<kind>
"""

import os
import warnings
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
ZENODO = "the Zenodo record listed in README.md"

# A file every data folder from the Zenodo record contains. Checking for it (and not
# just for a non-empty folder) matters: a fresh clone already has data/raw/README.md,
# so "not empty" would accept a data folder that holds no data.
DATA_SENTINEL = Path("interim") / "Ameralik_AM5.mat"


def _first_existing(env_var, default, what, sentinel):
    candidates = [Path(os.environ[env_var]).expanduser()] if os.environ.get(env_var) else []
    candidates.append(default)
    for i, c in enumerate(candidates):
        if (c / sentinel).is_file():
            return c
        if i == 0 and os.environ.get(env_var):
            warnings.warn(f"{env_var}={c} does not contain {sentinel}; trying the next location.")
    raise FileNotFoundError(
        f"No {what} found: none of these contains {sentinel}: {', '.join(map(str, candidates))}. "
        f"Download it from {ZENODO} and unpack it into {default}, or set {env_var}."
    )


def need(path, how_to_get):
    """Stop with a helpful message if an input file is missing; return the path."""
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(f"Missing input {path}. {how_to_get}")
    return path


DATA = _first_existing("AMERALIK_DATA", REPO / "data", "data folder", DATA_SENTINEL)
FIGURES = Path(os.environ["AMERALIK_FIGURES"]).expanduser() if os.environ.get("AMERALIK_FIGURES") \
    else REPO / "reports" / "figures"
FIGURES.mkdir(parents=True, exist_ok=True)

# The DMI air temperature is not in the Zenodo record (third-party data): see README.md.
DMI_HINT = ("Download the hourly data of DMI station 4250 (Nuuk) from the Danish Meteorological "
            "Institute and put 425000.csv and symbols_dmi.csv in <data>/external/DMI/ (see README.md).")


def raw(kind):
    """Root folder of the raw (third-party) data, only needed for src/preprocessing.

    kind = "obs":   CTD casts and station lists (CTD/2018, CTD/2019); env var AMERALIK_RAW_OBS
    kind = "racmo": RACMO2.3p2 runoff and masks (RACMO2.3p2/...);    env var AMERALIK_RAW_RACMO
    Default: <data>/raw/obs or <data>/raw/racmo. See data/raw/README.md for the sources.
    """
    options = {
        "obs": ("AMERALIK_RAW_OBS", "raw CTD data (Greenland Ecosystem Monitoring, MarineBasis Nuuk)"),
        "racmo": ("AMERALIK_RAW_RACMO", "RACMO2.3p2 runoff (IMAU, Utrecht University)"),
    }
    env_var, what = options[kind]
    d = Path(os.environ[env_var]).expanduser() if os.environ.get(env_var) else DATA / "raw" / kind
    if not d.is_dir():
        raise FileNotFoundError(f"{what} not found in {d}. Set {env_var} to its folder; "
                                f"see data/raw/README.md for where to get it.")
    return d

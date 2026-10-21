"""Locations of data, model runs and outputs for the Python figure scripts.

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2026-10-21

Same rules as src/paths.m. The data folder is the first of these that exists:
  1. environment variable AMERALIK_DATA (folder with external/, interim/, processed/)
  2. <repo>/data
Model runs: environment variable AMERALIK_MODELS, else <repo>/models.
"""

import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
ZENODO = "the Zenodo record listed in README.md"


def _first_existing(env_var, default, what):
    candidates = [Path(os.environ[env_var])] if os.environ.get(env_var) else []
    candidates.append(default)
    for c in candidates:
        if c.is_dir() and any(c.iterdir()):
            return c
    raise FileNotFoundError(
        f"No {what} found (looked in: {', '.join(map(str, candidates))}). "
        f"Download it from {ZENODO} into {default}, or set {env_var}."
    )


DATA = _first_existing("AMERALIK_DATA", REPO / "data", "data folder")
FIGURES = REPO / "reports" / "figures"
FIGURES.mkdir(parents=True, exist_ok=True)


def raw(kind):
    """Root folder of the raw (third-party) data, only needed for src/preprocessing.

    kind = "obs":   CTD casts and station lists (CTD/2018, CTD/2019); env var AMERALIK_RAW_OBS
    kind = "racmo": RACMO2.3p2 runoff and masks (RACMO2.3p2/...);    env var AMERALIK_RAW_RACMO
    Defaults are where they live on AV's machine; see data/raw/README.md for the sources.
    """
    options = {
        "obs": ("AMERALIK_RAW_OBS", Path.home() / "Library/CloudStorage/OneDrive-SharedLibraries-NIOZ"
                / "PhD Anneke Vries - General/Data",
                "raw CTD data (Greenland Ecosystem Monitoring, MarineBasis Nuuk)"),
        "racmo": ("AMERALIK_RAW_RACMO", Path("/Volumes/Intenso_Working_SSD/Work"),
                  "RACMO2.3p2 runoff (IMAU, Utrecht University)"),
    }
    env_var, default, what = options[kind]
    d = Path(os.environ[env_var]) if os.environ.get(env_var) else default
    if not d.is_dir():
        raise FileNotFoundError(f"{what} not found in {d}. Set {env_var} to its folder; "
                                f"see data/raw/README.md for where to get it.")
    return d

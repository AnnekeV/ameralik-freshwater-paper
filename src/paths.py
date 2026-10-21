"""Locations of data, model runs and outputs for the Python figure scripts.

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

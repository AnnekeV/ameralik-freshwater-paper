# Make the paper's figures and model runs.
#   make figures   all figures              -> reports/figures/
#   make fig04     one figure (targets below: fig03 fig04 fig05 fig06 fig07 fig09 figS6 figS7)
#   make model     re-run the 6 model runs   -> models/ (skips runs that already exist)
#   add RUNOFF=2026-05 to use the newer RACMO runoff (see below)
#
# Where things are (no machine-specific paths; first one set wins):
#   data        DATA=...    or env AMERALIK_DATA    or ./data
#   model runs  MODELS=...  or env AMERALIK_MODELS  or ./models
#   MATLAB      MATLAB=/path/to/matlab if `matlab` is not on your PATH
#   GSW toolbox env GSW_DIR, or ./external/gsw (see README)
# Optional MATLAB commands run before each MATLAB script, e.g.
#   make figures MATLAB_PRE="set(groot,'DefaultFigureVisible','off');"

MATLAB ?= matlab
PYTHON ?= python
MATLAB_PRE ?=
DATA   ?= $(if $(AMERALIK_DATA),$(AMERALIK_DATA),$(CURDIR)/data)
MODELS ?= $(if $(AMERALIK_MODELS),$(AMERALIK_MODELS),$(CURDIR)/models)

# RACMO runoff version for the model runs and the MATLAB figures:
#   2025-11 (default) = what the paper's runs used -> models/, reports/figures/
#   2026-05           = newer RACMO version       -> models/runoff_2026-05/, reports/figures/runoff_2026-05/
RUNOFF ?= 2025-11
ifeq ($(RUNOFF),2025-11)
  MODELS_DIR := $(MODELS)
  FIG_DIR    := $(CURDIR)/reports/figures
else
  MODELS_DIR := $(MODELS)/runoff_$(RUNOFF)
  FIG_DIR    := $(CURDIR)/reports/figures/runoff_$(RUNOFF)
endif
# Fig. 3 shows forcing only; it does not depend on RUNOFF.
FIG_PY := $(CURDIR)/reports/figures

MATLAB_ENV := AMERALIK_DATA=$(abspath $(DATA)) AMERALIK_MODELS=$(abspath $(MODELS_DIR)) \
              AMERALIK_FIGURES=$(FIG_DIR) AMERALIK_RUNOFF=$(RUNOFF)
# $(call matlab_run,<MATLAB commands>)
matlab_run = $(MATLAB_ENV) $(MATLAB) -batch "$(MATLAB_PRE) $(1)"

.PHONY: figures figures-matlab figures-python model \
        fig03 fig04 fig05 fig06 fig07 fig09 figS6 figS7

figures: figures-python figures-matlab

# All MATLAB figures in one MATLAB session (Figs. 4-9, S2-S7)
figures-matlab:
	$(call matlab_run,run('make_all_figures.m'))

figures-python: fig03

# Fig. 3 (forcing). Agg = the non-interactive backend the notebook used; a screen backend changes the layout
fig03:
	mkdir -p $(FIG_PY)
	MPLBACKEND=Agg AMERALIK_DATA=$(abspath $(DATA)) AMERALIK_FIGURES=$(FIG_PY) $(PYTHON) src/figures/fig03_forcing.py

# Fig. 4 (freshwater content)
fig04:
	$(call matlab_run,run('src/figures/fig04_fw_content.m'))

# Fig. 5 (T and S time series)
fig05:
	$(call matlab_run,run('src/figures/fig05_ts_timeseries.m'))

# Fig. 6 (raw panel; finished by hand) and Figs. S2, S3, S4 (density)
fig06:
	$(call matlab_run,run('src/figures/fig06_figS2_S4_density.m'))

# Figs. 7, 8 and S5 (freshwater budget and shelf export)
fig07:
	$(call matlab_run,run('src/figures/fig07_fig08_figS5_fw_budget.m'))

# Fig. 9 (model skill)
fig09:
	$(call matlab_run,run('src/figures/fig09_skill_metrics.m'))

# Figs. S6 (summer 2018) and S7 (summer 2019)
figS6:
	$(call matlab_run,SUMMER_YEAR = 2018; run('src/figures/figS6_figS7_summer_profiles.m'))
figS7:
	$(call matlab_run,SUMMER_YEAR = 2019; run('src/figures/figS6_figS7_summer_profiles.m'))

model:
	mkdir -p $(MODELS_DIR)
	$(call matlab_run,run('src/model/run_ameralik_sweep.m'))

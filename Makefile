# Make the paper's figures and model runs.
#   make figures   all figures            -> reports/figures/
#   make model     re-run the 6 model runs -> models/ (skips runs that already exist)
#   add RUNOFF=2026-05 to either to use the newer RACMO runoff (see below)
# Set MATLAB=/path/to/matlab if `matlab` is not on your PATH, and DATA=... if
# the data folder is not ./data (same as the AMERALIK_DATA environment variable).

MATLAB ?= matlab
# RACMO runoff version for `make model` / `make figures-matlab`:
#   2025-11 (default) = what the paper's runs used -> models/, reports/figures/
#   2026-05           = newer RACMO version       -> models/runoff_2026-05/, reports/figures/runoff_2026-05/
RUNOFF ?= 2025-11
ifeq ($(RUNOFF),2025-11)
  MODELS_DIR := models
  FIG_DIR    := reports/figures
else
  MODELS_DIR := models/runoff_$(RUNOFF)
  FIG_DIR    := reports/figures/runoff_$(RUNOFF)
endif
PYTHON ?= python
DATA   ?= data
FIG    := reports/figures

.PHONY: figures figures-matlab figures-python model

figures: figures-python figures-matlab

figures-matlab:
	AMERALIK_MODELS=$(CURDIR)/$(MODELS_DIR) AMERALIK_FIGURES=$(CURDIR)/$(FIG_DIR) $(MATLAB) -batch "run('make_all_figures.m')"

figures-python:
	mkdir -p $(FIG)
	# Agg = the non-interactive backend the notebook used; a screen backend changes the layout
	MPLBACKEND=Agg AMERALIK_DATA=$(DATA) $(PYTHON) src/figures/fig03_forcing.py
	# Fig. 10: the script joins Q1-Q4.pdf in the folder it is run from
	cd $(DATA)/external/conceptual_panels && $(PYTHON) $(CURDIR)/src/figures/fig10_conceptual.py
	mv $(DATA)/external/conceptual_panels/Q1-Q4_grid.pdf $(FIG)/fig10_conceptual.pdf
	$(PYTHON) src/figures/figS1_satellite_winter.py \
	    $(DATA)/external/sentinel2/2018-03-10-00_00_2018-03-10-23_59_Sentinel-2_L2A_True_color.jpg \
	    $(DATA)/external/sentinel2/2019-03-02-00_00_2019-03-02-23_59_Sentinel-2_L2A_True_color.jpg \
	    $(FIG)/figS1_satellite_winter.jpg

model:
	mkdir -p $(MODELS_DIR)
	AMERALIK_RUNOFF=$(RUNOFF) AMERALIK_MODELS=$(CURDIR)/$(MODELS_DIR) $(MATLAB) -batch "run('src/model/run_ameralik_sweep.m')"

# Make the paper's figures and model runs.
#   make figures   all figures            -> reports/figures/
#   make model     re-run the 6 model runs -> models/ (skips runs that already exist)
# Set MATLAB=/path/to/matlab if `matlab` is not on your PATH, and DATA=... if
# the data folder is not ./data (same as the AMERALIK_DATA environment variable).

MATLAB ?= matlab
PYTHON ?= python
DATA   ?= data
FIG    := reports/figures

.PHONY: figures figures-matlab figures-python model

figures: figures-python figures-matlab

figures-matlab:
	$(MATLAB) -batch "run('make_all_figures.m')"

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
	$(MATLAB) -batch "run('src/model/run_ameralik_sweep.m')"

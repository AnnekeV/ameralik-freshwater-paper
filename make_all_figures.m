%MAKE_ALL_FIGURES  Make all MATLAB figures of the paper, in paper order.
%   run('make_all_figures.m')        (or from a shell: make figures-matlab)
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2026-10-21
%
%   Aim:   one command that remakes every model-based figure (Figs. 4-9, S2-S7),
%          each script in its own workspace so no figure depends on another.
%   In:    models/ameralik_combined_*.mat (model runs), data/interim/Ameralik_AM5.mat
%          (set AMERALIK_MODELS / AMERALIK_FIGURES for another runoff version, see Makefile)
%   Out:   reports/figures/fig04_... to figS7_... (file name = printed figure number)
%
%   Assumptions:  model runs and data as archived on Zenodo (see README.md).
%   Dependencies: MATLAB R2025b, GSW-TEOS10 3.06, FjordRPM (external/fjordrpm; the figures only use plotting_code/cmocean.m)
%                 (external/fjordrpm), all found by src/paths.m.
%   See also: PATHS, src/figures/, Makefile (Python figures: make figures-python)

here = fileparts(mfilename('fullpath'));
figDir = fullfile(here, 'src', 'figures');

% {script, figures it makes, value of SUMMER_YEAR (only for the S6/S7 script)}
jobs = {
    'fig04_fw_content.m',              'Fig. 4',              [];
    'fig05_ts_timeseries.m',           'Fig. 5',              [];
    'fig06_figS2_S4_density.m',        'Fig. 6, S2, S3, S4',  [];
    'fig07_fig08_figS5_fw_budget.m',   'Fig. 7, 8, S5',       [];
    'fig09_skill_metrics.m',           'Fig. 9',              [];
    'figS6_figS7_summer_profiles.m',   'Fig. S6',             2018;
    'figS6_figS7_summer_profiles.m',   'Fig. S7',             2019;
};

for k = 1:size(jobs, 1)
    fprintf('\n=== %s  (%s) ===\n', jobs{k, 2}, jobs{k, 1});
    runInOwnWorkspace(fullfile(figDir, jobs{k, 1}), jobs{k, 3});
    close all
end
fprintf('\nAll MATLAB figures written to %s\n', fullfile(here, 'reports', 'figures'));

function runInOwnWorkspace(script, SUMMER_YEAR) %#ok<INUSD>
% Each script runs in this function's workspace, so a 'clear' inside one
% script cannot remove variables of another, and no script can depend on
% variables left behind by an earlier one. SUMMER_YEAR is read by the S6/S7 script.
if isempty(SUMMER_YEAR), clear SUMMER_YEAR; end
run(script);
end

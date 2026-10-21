%MAKE_ALL_FIGURES  Make every MATLAB figure of the paper, in paper order.
%   Run from MATLAB:   run('make_all_figures.m')
%   or from a shell:   make figures-matlab
%   Needs the model runs in models/ and the data in data/ (see README.md).
%   Output: reports/figures/fig04_... to figS7_... (names = printed figure numbers).
%   The Python figures (Fig. 3, 10, S1) are made by `make figures-python`.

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

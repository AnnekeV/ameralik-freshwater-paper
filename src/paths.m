function p = paths()
%PATHS  Locations of data, model runs and outputs, and set the MATLAB path.
%   p = paths() returns a struct with fields
%     repo     repository root
%     data     data folder (external/, interim/, processed/)
%     models   folder with the ameralik_combined_Kb*_C0*.mat model runs
%     figures  output folder for figures (reports/figures, or env var AMERALIK_FIGURES)
%     checks   output folder for the number checks (reports/checks)
%   and adds to the MATLAB path: src/helpers, the FjordRPM model code
%   (external/fjordrpm/simulation_code + plotting_code) and the GSW toolbox.
%
%   Folders are found in this order (first that exists wins):
%     data    env var AMERALIK_DATA   -> <repo>/data
%     models  env var AMERALIK_MODELS -> <repo>/models
%     GSW     env var GSW_DIR         -> <repo>/external/gsw -> ~/Documents/gsw_matlab_v3_06_16
%   Nothing is saved to the MATLAB path permanently (no savepath).

zenodo = 'the Zenodo record listed in README.md';

p.repo    = fileparts(fileparts(mfilename('fullpath')));
p.data    = firstExisting('AMERALIK_DATA',   fullfile(p.repo, 'data'),   'data folder',    zenodo);
p.models  = fullfile(p.repo, 'models');
if ~isempty(getenv('AMERALIK_MODELS')), p.models = getenv('AMERALIK_MODELS'); end
if ~exist(p.models, 'dir'), mkdir(p.models); end
if isempty(dir(fullfile(p.models, 'ameralik_combined_*.mat')))
    warning('paths:noModelRuns', ['No model runs in %s. Download them from %s, ' ...
            'or make them with src/model/run_ameralik_sweep.m.'], p.models, zenodo);
end
p.figures = fullfile(p.repo, 'reports', 'figures');
if ~isempty(getenv('AMERALIK_FIGURES')), p.figures = getenv('AMERALIK_FIGURES'); end
p.checks  = fullfile(p.repo, 'reports', 'checks');
if ~isempty(getenv('AMERALIK_CHECKS')), p.checks = getenv('AMERALIK_CHECKS'); end
if ~exist(p.figures, 'dir'), mkdir(p.figures); end

fjordrpm = fullfile(p.repo, 'external', 'fjordrpm');
if ~exist(fullfile(fjordrpm, 'simulation_code', 'run_model.m'), 'file')
    error('paths:fjordrpm', ['FjordRPM not found in %s.\nRun: git submodule update --init ' ...
        '(model version: tag ameralik-paper-v1 of github.com/AnnekeV/fjordrpm_Ameralik).'], fjordrpm);
end

gsw = firstExisting('GSW_DIR', {fullfile(p.repo, 'external', 'gsw'), ...
                    fullfile(char(java.lang.System.getProperty('user.home')), 'Documents', 'gsw_matlab_v3_06_16')}, ...
                    'GSW (TEOS-10) toolbox', 'https://www.teos-10.org (version 3.06)');

addpath(fullfile(p.repo, 'src', 'helpers'), ...
        fullfile(fjordrpm, 'simulation_code'), fullfile(fjordrpm, 'plotting_code'), ...
        gsw, fullfile(gsw, 'library'));
end

function d = firstExisting(envVar, defaults, what, source)
if ischar(defaults), defaults = {defaults}; end
candidates = defaults;
if ~isempty(getenv(envVar)), candidates = [{getenv(envVar)}, candidates]; end
for k = 1:numel(candidates)
    if exist(candidates{k}, 'dir') && numel(dir(candidates{k})) > 2
        d = candidates{k};
        return
    end
end
error('paths:missing', 'No %s found. Looked in:\n  %s\nGet it from %s, or set %s.', ...
      what, strjoin(candidates, '\n  '), source, envVar);
end

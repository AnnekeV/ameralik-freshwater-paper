function p = paths()
%PATHS  Where data, model runs and outputs are; puts helpers, FjordRPM and GSW on the path.
%   pth = paths()
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2026-11-30
%
%   Aim:   no script contains a machine-specific path. Data: $AMERALIK_DATA, else <repo>/data.
%          Model runs: $AMERALIK_MODELS, else <repo>/models. Figures: $AMERALIK_FIGURES,
%          else <repo>/reports/figures. GSW: $GSW_DIR, else <repo>/external/gsw.
%   Out:   struct with repo, data, models, figures, checks; stops with a message saying
%          where to get anything that is missing. Never calls savepath. Sets the figure
%          theme to light for the current MATLAB session (not saved).
%
%   p = paths() returns a struct with fields
%     repo     repository root
%     data     data folder (external/, interim/, processed/)
%     models   folder with the ameralik_combined_Kb*_C0*.mat model runs
%     figures  output folder for figures (reports/figures, or env var AMERALIK_FIGURES)
%     checks   output folder for the number checks (reports/checks)
%   and adds to the MATLAB path: src/helpers, the FjordRPM model code
%   (external/fjordrpm/simulation_code + plotting_code) and the GSW toolbox.
%
%   Folders are found in this order (first one that holds the named file wins):
%     data    env var AMERALIK_DATA   -> <repo>/data           (interim/Ameralik_AM5.mat)
%     models  env var AMERALIK_MODELS -> <repo>/models
%     GSW     env var GSW_DIR         -> <repo>/external/gsw   (gsw_SA_from_SP.m)
%   A file is checked, not just a non-empty folder: a fresh clone already has
%   data/raw/README.md, so "not empty" would accept a data folder without data.
%   Nothing is saved to the MATLAB path permanently (no savepath).

zenodo = 'the Zenodo record listed in README.md';

% Light figure theme for this MATLAB session. From R2025a the figure theme follows the
% operating system, and in dark mode exported figures get a black background, so the
% figures would depend on the time of day. Older versions have no themes (nothing to do).
try
    s = settings;
    s.matlab.appearance.figure.GraphicsTheme.TemporaryValue = 'light';
catch
end

p.repo    = fileparts(fileparts(mfilename('fullpath')));
p.data    = firstExisting('AMERALIK_DATA', fullfile(p.repo, 'data'), ...
                          fullfile('interim', 'Ameralik_AM5.mat'), 'data folder', zenodo);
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
        '(model version: github.com/fjord-mix/fjordrpm, see README.md, Model version).'], fjordrpm);
end

gsw = firstExisting('GSW_DIR', fullfile(p.repo, 'external', 'gsw'), 'gsw_SA_from_SP.m', ...
                    'GSW (TEOS-10) toolbox', ['https://www.teos-10.org (version 3.06; use the folder ' ...
                    'with the gsw_*.m files and library/, see README.md)']);

addpath(fullfile(p.repo, 'src', 'helpers'), ...
        fullfile(fjordrpm, 'simulation_code'), fullfile(fjordrpm, 'plotting_code'), ...
        gsw, fullfile(gsw, 'library'));
end

function d = firstExisting(envVar, defaults, sentinel, what, source)
% First candidate folder (env var first, then defaults) that contains the file sentinel.
if ischar(defaults), defaults = {defaults}; end
candidates = defaults;
if ~isempty(getenv(envVar)), candidates = [{getenv(envVar)}, candidates]; end
for k = 1:numel(candidates)
    if exist(fullfile(candidates{k}, sentinel), 'file')
        d = candidates{k};
        return
    end
    if k == 1 && ~isempty(getenv(envVar))
        warning('paths:envIgnored', '%s=%s does not contain %s; trying the next location.', ...
                envVar, candidates{k}, sentinel);
    end
end
error('paths:missing', 'No %s found: none of these contains %s:\n  %s\nGet it from %s, or set %s.', ...
      what, sentinel, strjoin(candidates, '\n  '), source, envVar);
end

%RUN_AMERALIK_SWEEP  Run FjordRPM for Ameralik 2018-2019 for six mixing / shelf-exchange settings.
%   run('src/model/run_ameralik_sweep.m')     (or: make model)
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2026-05-19 (the runs in models/ were made with this version)
%
%   Aim:   simulate the seasonal cycle of T, S and freshwater in Ameralik, testing
%          vertical background mixing Kb = 1e-5, 1e-4, 1e-3 m2/s and
%          shelf-exchange efficiency C0 = 1e4, 1e5 s.
%   In:    data/interim/CTDs/*.csv        GF3 shelf profiles (boundary forcing)
%          data/interim/Ameralik_AM5.mat  AM5 winter-mean profile (initial state)
%          data/processed/runoff_2025-11/racmo_ameralik_total_runoff_2018_2019.csv  runoff (m3/s),
%              or runoff_2026-05/ per source with AMERALIK_RUNOFF=2026-05
%          data/external/DMI/425000.csv   Nuuk 2-m air temperature (degC, hourly)
%   Out:   models/ameralik_combined_Kb<Kb>_C0<C0>.mat with s (daily output),
%          p (parameters), t, f_run (forcing as used), a (initial layers)
%
%   Assumptions:  layers 2 m (0-50 m), 5 m (50-110 m), 10 m (110-700 m);
%                 time step 0.005 d; output daily; river water T = 0 degC, S = 0;
%                 runoff interpolated linearly from monthly values to the
%                 hourly air-temperature times.
%   Dependencies: FjordRPM (external/fjordrpm; see README.md, Model version), GSW 3.06.
%   See also: PARAMETERS_AMERALIK, RUN_MODEL, CALCULATEDENSITY
%
%% =========================================================
%  PARAMETER SWEEP: FjordRPM Ameralik simulations
%  Loops over Kb (vertical mixing) and C0 (shelf exchange)
%  with optional sensitivity runs (no air-sea, no runoff)
%
%  Output: one .mat file per parameter combination
%  Timestep saved: daily (730 points for 2018-2019)
%% =========================================================

clear; close all;

%% --- Paths --------------------------------------------------------------
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();   % data, model runs, output folders; sets the MATLAB path
% FjordRPM (simulation_code) and GSW are added by paths(); before, the whole
% fjordrpm folder was added with genpath (no duplicate function names there).

saveFolder      = fullfile(pth.data, 'interim');
folder_profiles = fullfile(pth.data, 'interim', 'CTDs');

%% --- Parameter grid to sweep --------------------------------------------
Kb_vals = [1e-5, 1e-4, 1e-3];   % vertical mixing coefficients
C0_vals = [1e4,  1e5];           % shelf exchange coefficients

%% --- Sensitivity run flags ----------------------------------------------
% Each entry: {label_suffix, disable_air_sea, disable_runoff}
% The base run (no flags) is always included automatically.
sensitivity_runs = {
    '',             false, false;   % base run
    % '_no_air_sea',  true,  false;   % no air-sea heat flux
    % '_no_runoff',   false, true;    % no runoff
};

%% --- Fixed model setup --------------------------------------------------
p = default_parameters;
p = parameters_ameralik;

% Layer thicknesses
layers_2m  = 2  * ones(50/2,        1);
layers_5m  = 5  * ones((110-50)/5,  1);
layers_10m = 10 * ones((p.H-110)/10, 1);
a.H0 = [layers_2m; layers_5m; layers_10m];
p.N  = length(a.H0);

% Tidal parameters
p.A0             = 1e-12;
p.period_tide    = (12 + 25/60) * 60 * 60;   % seconds
p.dz_tide        = p.Hsill + (p.H - p.Hsill) / 3;
p.dz_distribution_scale = p.H;
p.phi            = 0;
p.u_tide_max     = (2 * pi * p.W * p.L * p.A0) / (p.Hsill * p.W * p.period_tide);

% Subglacial discharge depth
p.Hgl = 200;
p.Wp  = 200;

%% --- Time setup ---------------------------------------------------------
dt      = 0.005;                          % model timestep (days)
t_start = datenum(datetime(2018, 1, 1));
t_end   = datenum(datetime(2019, 12, 31));
t       = t_start : dt : t_end;          % full model time vector

% Save output daily (730 points) — avoids huge files from sub-daily dt
p.t_save = t_start : 1 : t_end;

%% --- Load observational data --------------------------------------------
% (Ameralik_mean_daily.mat was loaded here but never used; dropped)
load(fullfile(saveFolder, 'Ameralik_AM5.mat'));

mask1819 = @(time) (year(time) == 2018 | year(time) == 2019);

%% --- Air temperature forcing --------------------------------------------
% DMI station 4250 (Nuuk), hourly, UTC. Raw station file if present, else the processed
% 2018-2019 subset that is in the Zenodo record (made and checked against these runs by
% src/preprocessing/prep04_air_temperature_dmi.m; both give identical numbers).
file_dmi  = fullfile(pth.data, 'external', 'DMI', '425000.csv');
file_proc = fullfile(pth.data, 'processed', 'dmi_4250_nuuk_air_temperature_2018_2019.csv');
if isfile(file_dmi)
    fprintf('Air temperature: raw DMI file %s\n', file_dmi);
    T_temp = readtable(file_dmi, ...
        'Delimiter', ';', 'ReadVariableNames', true, 'VariableNamingRule', 'preserve');
    T_temp.Properties.VariableNames{'Hour(utc)'} = 'Hour_utc';
    T_temp.Properties.VariableNames{'101'}       = 'temperature';
    T_temp.time = datetime(T_temp.Year, T_temp.Month, T_temp.Day, T_temp.Hour_utc, 0, 0);
elseif isfile(file_proc)
    fprintf('Air temperature: processed file %s\n', file_proc);
    T_temp = readtable(file_proc, 'CommentStyle', '#', 'VariableNamingRule', 'preserve');
    T_temp.time        = T_temp.time_utc;
    T_temp.temperature = T_temp.air_temperature_degC;
else
    error('sweep:noDMI', ['No air temperature: neither %s nor %s exists. The processed file is ' ...
        'in the Zenodo record; see README.md.'], file_proc, file_dmi);
end
T_temp = T_temp(mask1819(T_temp.time), :);

f.tsurf = datenum(T_temp.time).';
f.Ta    = T_temp.temperature.';

%% --- Runoff forcing -----------------------------------------------------
% Two RACMO versions (set with environment variable AMERALIK_RUNOFF):
%   2025-11 (default): the runoff the paper's runs used; only the total survives,
%                      recovered by src/preprocessing/prep00_runoff_used_in_runs.m
%   2026-05:           newer RACMO version, per source (ice sheet, ice caps, tundra)
runoff_version = getenv('AMERALIK_RUNOFF');
if isempty(runoff_version), runoff_version = '2025-11'; end
runoffDir = fullfile(pth.data, 'processed', ['runoff_' runoff_version]);
fprintf('Runoff version %s (%s)\n', runoff_version, runoffDir);
switch runoff_version
    case '2025-11'
        T_total  = readtable(fullfile(runoffDir, 'racmo_ameralik_total_runoff_2018_2019.csv'), ...
                             'VariableNamingRule', 'preserve', 'CommentStyle', '#');
        T_total  = T_total(mask1819(T_total.time), :);
        runoff   = T_total.runoff_m3_s.';
        t_runoff = datenum(T_total.time(:)).';
    case '2026-05'
        T_GIC    = readtable(fullfile(runoffDir, 'racmo_ameralik_gic_runoff_2015_2020.csv'),    'VariableNamingRule', 'preserve');
        T_GrIS   = readtable(fullfile(runoffDir, 'racmo_ameralik_gris_runoff_2015_2020.csv'),   'VariableNamingRule', 'preserve');
        T_Tundra = readtable(fullfile(runoffDir, 'racmo_ameralik_tundra_runoff_2015_2020.csv'), 'VariableNamingRule', 'preserve');

        T_GIC    = T_GIC(mask1819(T_GIC.time),       :);
        T_GrIS   = T_GrIS(mask1819(T_GrIS.time),     :);
        T_Tundra = T_Tundra(mask1819(T_Tundra.time), :);

        runoff   = (T_GIC.runoff_m3_s + T_GrIS.runoff_m3_s + T_Tundra.runoff_m3_s).';
        t_runoff = datenum(T_GIC.time(:)).';
    otherwise
        error('Unknown runoff version "%s" (use 2025-11 or 2026-05)', runoff_version);
end

% Extend time series at both ends to avoid extrapolation
dt_rn        = median(diff(t_runoff));
t_runoff_ext = [t_runoff(1)-dt_rn,  t_runoff,  t_runoff(end)+dt_rn];
runoff_ext   = [runoff(1),          runoff,     runoff(end)];

f_runoff_base = interp1(t_runoff_ext, runoff_ext, f.tsurf, 'linear');  % full runoff timeseries
f.Tr = 0 * f.tsurf;
f.Sr = 0 * f.tsurf;

%% --- Shelf forcing (CTD profiles) ---------------------------------------
individual_profiles = sort({ ...
    '20180110_HS180110', '20180226_HS180226', '20180312_HS180312', '20180419_HS180419', ...
    '20180524_HS180524', '20180619_HS180619', '20180730_HS180730', '20180824_HS180824', ...
    '20180924_HS180924', '20181119_HS181119', '20181128_HS181128', '20181217_HS181217', ...
    '20190123_HS190123', '20190213_HS190213', '20190328_HS190328', '20190423_HS190423', ...
    '20190514_HS190514', '20190521_HS190521', '20190619_HS190619', '20190716_HS190716', ...
    '20190819_HS190819', '20190916_GF19131',  '20190924_HS190924', '20191022_HS191022', ...
    '20191120_HS191120', '20191209_HS191209' ...
});

for k = 1:length(individual_profiles)
    data = readtable(fullfile(folder_profiles, [individual_profiles{k}, '.csv']), ...
        'VariableNamingRule', 'preserve');
    lastRow = data(end, :);
    while lastRow.pressure < p.H
        lastRow.pressure = lastRow.pressure + 1;
        data = [data; lastRow];   %#ok<AGROW>
    end
    f.Ss(:, k) = data.salinity;
    f.Ts(:, k) = data.potential_temperature;
    f.ts(k)    = datenum(datetime(data.datedatetime(1)));
    % All casts are combined by column position and share the depth axis f.zs taken
    % from the last cast below, so every cast must have the same pressure grid.
    if k == 1, pressure_first = data.pressure(:); end
    assert(isequal(data.pressure(:), pressure_first), 'sweep:shelfGrid', ...
        'Shelf cast %s has a different pressure grid than the first cast', individual_profiles{k});
end
f.ts = [t_start,     f.ts,     t_end + 1];
f.Ts = [f.Ts(:, 1), f.Ts, f.Ts(:, end)];
f.Ss = [f.Ss(:, 1), f.Ss, f.Ss(:, end)];
f.zs = -(data.pressure(:));     % (:) forces column regardless

%% --- Subglacial discharge -----------------------------------------------
f.tsg = t;
f.Qsg = 0 * f.tsg;

%% --- Initial conditions -------------------------------------------------
% The paper runs passed a fifth argument 'nearest' to the fork's bin_shelf_profiles, which
% ignored it (pchip inside the measured depths, nearest outside, as upstream does with four
% arguments). Without it, upstream FjordRPM gives exactly the archived a.T0 and a.S0.
[a.T0, a.S0] = bin_shelf_profiles(AM5.T_init, AM5.S_init, AM5.depths * -1, a.H0);
a.I0 = 0 * a.H0;

%% =========================================================
%  MAIN SWEEP
%% =========================================================
nKb   = numel(Kb_vals);
nC0   = numel(C0_vals);
nSens = size(sensitivity_runs, 1);
total = nKb * nC0 * nSens;
count = 0;

fprintf('\n========================================\n');
fprintf('  Starting sweep: %d x %d = %d base runs\n', nKb, nC0, nKb*nC0);
fprintf('  x %d sensitivity variants = %d total\n', nSens, total);
fprintf('========================================\n\n');

for iKb = 1:nKb
    for iC0 = 1:nC0
        for iSens = 1:nSens

            count = count + 1;
            suffix         = sensitivity_runs{iSens, 1};
            no_air_sea     = sensitivity_runs{iSens, 2};
            no_runoff      = sensitivity_runs{iSens, 3};

            p.Kb = Kb_vals(iKb);
            p.C0 = C0_vals(iC0);

            savename = fullfile(pth.models, sprintf('ameralik_combined_Kb%0.0e_C0%0.0e%s.mat', p.Kb, p.C0, suffix));

            % Skip if file already exists (comment out to rerun everything)
            if isfile(savename)
                fprintf('[%d/%d] SKIPPING (exists): %s\n', count, total, savename);
                continue
            end

            fprintf('[%d/%d] Running: %s\n', count, total, savename);

            % --- Apply sensitivity flags ---------------------------------
            f_run = f;   % copy forcing so base f is never modified

            if no_runoff
                f_run.Qr = 0 * f.tsurf;   % zero out surface runoff
            else
                f_run.Qr = f_runoff_base;
            end

            if no_air_sea
                % Zero air-sea heat flux: set air temp equal to ocean SST
                % so there is no temperature gradient driving exchange.
                % Simplest approach: set Ta = 0 and rely on p flags if available,
                % otherwise override here.
                f_run.Ta = NaN;   % was np.nan (Python syntax); branch is off in the paper runs
            end

            % --- Run model -----------------------------------------------
            tic
            s = run_model(p, t, f_run, a);
            s.rho  = calculateDensity(s.S,  s.T);
            s.rhos = calculateDensity(s.Ss, s.Ts);
            elapsed = toc;

            % --- Save ----------------------------------------------------
            save(savename, 's', 'p', 't', 'f_run', 'a');
            fprintf('    Done in %.1f s  →  saved %s  (length s.t = %d)\n\n', ...
                elapsed, savename, length(s.t));
        end
    end
end

fprintf('========================================\n');
fprintf('  Sweep complete. %d files saved.\n', count);
fprintf('========================================\n');

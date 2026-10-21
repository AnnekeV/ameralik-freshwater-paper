%% check_river_volume.m
% Follow-up to A1/A3 (2026-10-16): does the river freshwater volume that enters
% the model match the RACMO runoff it is built from?
%
% Compares, per year (2018, 2019), in km3:
%   1. RACMO monthly CSVs (sum of runoff_m3_month, GrIS + GIC + tundra), the same
%      files run_ameralik_sweep.m reads (data/processed/racmo_ameralik_*_2015_2020.csv)
%   2. the forcing f_run.Qr saved in the run, integrated over f_run.tsurf (trapz)
%   3. the river term the model actually received: s.QVsurf summed over layers,
%      integrated over the saved daily output (as compute_budget does)
% plus the sampling of f_run.tsurf (DMI hourly air-temperature time axis), since
% run_ameralik_sweep.m interpolates runoff onto that axis.
%
% Reads data read-only; writes only into this folder: check_river_volume.csv
% Run from anywhere:  matlab -batch "run('<this file>')"

clear; close all;
here     = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..'));   % src/ (for paths.m)
pth      = paths();              % data, model runs, output folders; sets the MATLAB path
modelDir = pth.models;
procDir  = fullfile(pth.data, 'processed');
runFile  = 'ameralik_combined_Kb1e-03_C01e+05.mat';   % river forcing is identical in all runs (check_forcing_A1_A2)

m = load(fullfile(modelDir, runFile), 's', 'f_run');
f = m.f_run;  s = m.s;

% 1. RACMO CSVs
src = {'gris', 'gic', 'tundra'};
vol = 0;
for k = 1:numel(src)
    T = readtable(fullfile(procDir, sprintf('racmo_ameralik_%s_runoff_2015_2020.csv', src{k})), ...
                  'VariableNamingRule', 'preserve');
    if k == 1, tcsv = T.time; else, assert(isequal(T.time, tcsv), 'CSV time axes differ'); end
    vol = vol + T.runoff_m3_month;
end
tsurf = datetime(f.tsurf, 'ConvertFrom', 'datenum');
tout  = datetime(s.t, 'ConvertFrom', 'datenum');
Qsurf = sum(s.QVsurf, 1);                              % m3/s, all layers

rows = {};
fprintf('\n%-6s %12s %14s %14s %12s %10s %10s %12s\n', 'year', 'RACMO_csv', 'f_run.Qr_int', 'model_QVsurf', 'model/csv', 'n_hours', 'expected', 'max_gap_h');
for y = [2018 2019]
    v_csv = sum(vol(year(tcsv) == y)) / 1e9;

    i  = year(tsurf) == y;
    tt = f.tsurf(i) * 86400;
    v_force = trapz(tt, f.Qr(i)) / 1e9;
    gaps = diff(f.tsurf(i)) * 24;                      % hours

    j  = year(tout) == y;
    v_model = sum(Qsurf(j)) * 86400 / 1e9;             % daily samples x 1 day, as compute_budget/cumsum

    nexp = 24 * days(datetime(y+1,1,1) - datetime(y,1,1));
    fprintf('%-6d %12.3f %14.3f %14.3f %12.3f %10d %10d %12.1f\n', y, v_csv, v_force, v_model, ...
        v_model / v_csv, sum(i), nexp, max(gaps));
    rows(end+1, :) = {y, v_csv, v_force, v_model, v_model / v_csv, sum(i), nexp, max(gaps), mean(f.Qr(i)), mean(Qsurf(j))}; %#ok<AGROW>
end
R = cell2table(rows, 'VariableNames', {'year', 'racmo_csv_km3', 'forcing_Qr_integrated_km3', ...
    'model_QVsurf_km3', 'model_over_csv', 'n_hourly_samples', 'expected_hours', 'max_gap_hours', ...
    'mean_Qr_over_samples_m3s', 'mean_QVsurf_daily_m3s'});

% Where is the extra volume? monthly comparison for both years
fprintf('\nMonthly volume, km3 (RACMO csv vs f_run.Qr integrated):\n');
mrows = {};
for y = [2018 2019]
    for mo = 1:12
        a = sum(vol(year(tcsv) == y & month(tcsv) == mo)) / 1e9;
        i = year(tsurf) == y & month(tsurf) == mo;
        b = trapz(f.tsurf(i) * 86400, f.Qr(i)) / 1e9;
        mrows(end+1, :) = {y, mo, a, b, b - a, sum(i)}; %#ok<AGROW>
    end
end
M = cell2table(mrows, 'VariableNames', {'year', 'month', 'racmo_csv_km3', 'forcing_km3', 'diff_km3', 'n_hourly_samples'});
disp(M);

%% Rebuild Qr exactly as run_ameralik_sweep.m L87-99 and compare with the saved f_run.Qr
in1819 = year(tcsv) == 2018 | year(tcsv) == 2019;
q = 0;
for k = 1:numel(src)
    T = readtable(fullfile(procDir, sprintf('racmo_ameralik_%s_runoff_2015_2020.csv', src{k})), ...
                  'VariableNamingRule', 'preserve');
    q = q + T.runoff_m3_s;
end
q = q(in1819).';  tq = datenum(tcsv(in1819)).';
dq = median(diff(tq));
Qr_rebuilt = interp1([tq(1)-dq, tq, tq(end)+dq], [q(1), q, q(end)], f.tsurf, 'linear');
fprintf('\nmax |f_run.Qr - rebuilt Qr| = %.3g m3/s\n', max(abs(Qr_rebuilt - f.Qr)));
dts = diff(f.tsurf) * 24;
fprintf('tsurf: %d samples, %d unique, %d non-increasing steps, %d steps > 1.5 h, sum of steps > 1.5 h = %.0f h\n', ...
    numel(f.tsurf), numel(unique(f.tsurf)), sum(dts <= 0), sum(dts > 1.5), sum(dts(dts > 1.5)));
fprintf('tsurf steps (h): min %.3f, median %.3f, max %.1f\n', min(dts), median(dts), max(dts));
for y = [2018 2019]
    th = datenum(datetime(y,1,1)) : 1/24 : datenum(datetime(y,12,31,23,0,0));
    qh = interp1([tq(1)-dq, tq, tq(end)+dq], [q(1), q, q(end)], th, 'linear');
    fprintf('%d: rebuilt Qr on a complete hourly axis = %.3f km3\n', y, trapz(th * 86400, qh) / 1e9);
end

out = fullfile(pth.checks, 'check_river_volume.csv');
fid = fopen(out, 'w');
fprintf(fid, '# River freshwater volume: RACMO CSV vs forcing f_run.Qr vs model QVsurf, per year\n');
fprintf(fid, '# source: %s (f_run, s), racmo_ameralik_{gris,gic,tundra}_runoff_2015_2020.csv; script: src/checks/check_river_volume.m; %s\n', ...
    runFile, datestr(now, 'yyyy-mm-dd HH:MM'));
fclose(fid);
writetable(R, out, 'WriteMode', 'append');
writetable(M, fullfile(pth.checks, 'check_river_volume_monthly.csv'));
fprintf('Wrote %s and check_river_volume_monthly.csv\n', out);

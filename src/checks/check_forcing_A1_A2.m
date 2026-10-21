%% check_forcing_A1_A2.m
% Checks A1 and A2 of STATUS-and-rerun-plan.md (2026-10-16), against the forcing
% that was actually used: the f_run struct saved inside each model output .mat
% (written by run_ameralik_sweep.m), not against the run script.
%
%  A1: river (surface freshwater) temperature f_run.Tr and salinity f_run.Sr;
%      subglacial discharge f_run.Qsg.
%  A2: shelf (GF3) profiles: deepest measured pressure per cast (from the CSVs
%      the run script reads) vs sill depth p.Hsill, and how the profile is filled
%      below that (compares f_run.Ss below the deepest measurement with the
%      deepest measured value).
%
% Reads model output and CTD CSVs read-only; writes only into this folder:
%   check_forcing_A1_A2.csv, check_forcing_A1_A2.png
% Run from anywhere:  matlab -batch "run('<this file>')"

clear; close all;
here     = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..'));   % src/ (for paths.m)
pth      = paths();              % data, model runs, output folders; sets the MATLAB path
modelDir = pth.models;
ctdDir   = fullfile(pth.data, 'interim', 'CTDs');

%% A1: river T/S and subglacial discharge in every saved run
files = dir(fullfile(modelDir, 'ameralik_combined_Kb*_C0*.mat'));
assert(~isempty(files), 'No model output found in %s', modelDir);
fprintf('\n=== A1: surface freshwater (river) forcing as saved in f_run ===\n');
fprintf('%-40s %8s %8s %8s %8s %10s %10s %8s\n', 'file', 'minTr', 'maxTr', 'minSr', 'maxSr', 'meanQr', 'maxQr', 'maxQsg');
for k = 1:numel(files)
    m = load(fullfile(files(k).folder, files(k).name), 'f_run', 'p');
    f = m.f_run;
    fprintf('%-40s %8.3g %8.3g %8.3g %8.3g %10.1f %10.1f %8.3g\n', files(k).name, ...
        min(f.Tr), max(f.Tr), min(f.Sr), max(f.Sr), mean(f.Qr), max(f.Qr), max(abs(f.Qsg)));
    A1(k) = struct('file', files(k).name, 'Tr_min', min(f.Tr), 'Tr_max', max(f.Tr), ...
        'Sr_min', min(f.Sr), 'Sr_max', max(f.Sr), 'Qsg_maxabs', max(abs(f.Qsg))); %#ok<SAGROW>
end
Hsill = m.p.Hsill;
fs    = m.f_run;   % shelf forcing is the same in all runs (checked below)
for k = 1:numel(files)
    mk = load(fullfile(files(k).folder, files(k).name), 'f_run');
    assert(isequal(mk.f_run.Ss, fs.Ss) && isequal(mk.f_run.ts, fs.ts), ...
        'Shelf forcing differs between runs: %s', files(k).name);
end

%% A2: per-cast deepest measurement and fill below it
% The cast list is taken from f_run.ts (dates) and matched to the CSV files the
% run script reads (data/interim/CTDs/YYYYMMDD_<name>.csv).
csvs = dir(fullfile(ctdDir, '20*.csv'));
castDates = datetime(fs.ts(2:end-1), 'ConvertFrom', 'datenum');   % drop the padded first/last
zs = -fs.zs(:);                                                       % depth (dbar used as m), positive down
fprintf('\n=== A2: shelf profiles (GF3) used as forcing; sill depth p.Hsill = %g m ===\n', Hsill);
fprintf('%-24s %12s %12s %14s %14s\n', 'cast', 'deepest_dbar', 'reaches_sill', 'S_at_deepest', 'S_below_const');
rows = {};
for k = 1:numel(castDates)
    tag  = datestr(castDates(k), 'yyyymmdd');
    hit  = csvs(startsWith({csvs.name}, tag));
    assert(numel(hit) == 1, 'Expected one CSV for %s, found %d', tag, numel(hit));
    T    = readtable(fullfile(hit.folder, hit.name), 'VariableNamingRule', 'preserve');
    pmax = max(T.pressure);
    Sdeep = T.salinity(end);
    below = zs > pmax;
    constBelow = all(abs(fs.Ss(below, k+1) - Sdeep) < 1e-12);   % +1: column 1 is the padded start
    fprintf('%-24s %12.0f %12d %14.3f %14d\n', hit.name(1:end-4), pmax, pmax >= Hsill, Sdeep, constBelow);
    rows(end+1, :) = {hit.name(1:end-4), pmax, pmax >= Hsill, Sdeep, constBelow}; %#ok<AGROW>
end
A2 = cell2table(rows, 'VariableNames', {'cast', 'deepest_pressure_dbar', 'reaches_sill', ...
                                        'salinity_at_deepest', 'held_constant_below'});
fprintf('\nShallowest cast bottom: %.0f dbar (%s); all reach sill: %d; all held constant below: %d\n', ...
    min(A2.deepest_pressure_dbar), A2.cast{A2.deepest_pressure_dbar == min(A2.deepest_pressure_dbar)}, ...
    all(A2.reaches_sill), all(A2.held_constant_below));

%% Write outputs (with provenance header)
out = fullfile(pth.checks, 'check_forcing_A1_A2.csv');
fid = fopen(out, 'w');
fprintf(fid, '# A2 table: shelf (GF3) casts used as forcing in ameralik_combined_*.mat (f_run.Ss)\n');
fprintf(fid, '# source: %s (CSV), %s (f_run); script: src/checks/check_forcing_A1_A2.m; %s\n', ...
    ctdDir, files(end).name, datestr(now, 'yyyy-mm-dd HH:MM'));
fprintf(fid, '# A1: f_run.Tr in [%g, %g] degC, f_run.Sr in [%g, %g], max|Qsg| = %g, in all %d runs\n', ...
    min([A1.Tr_min]), max([A1.Tr_max]), min([A1.Sr_min]), max([A1.Sr_max]), max([A1.Qsg_maxabs]), numel(A1));
fclose(fid);
writetable(A2, out, 'WriteMode', 'append', 'WriteVariableNames', true);

% Check figure: forcing salinity per cast with deepest measurement and sill
fig = figure('Visible', 'off', 'Position', [100 100 900 500]);
hold on;
cols = parula(numel(castDates));
for k = 1:numel(castDates)
    plot(fs.Ss(:, k+1), zs, 'Color', cols(k,:));
    plot(A2.salinity_at_deepest(k), A2.deepest_pressure_dbar(k), 'ko', 'MarkerSize', 4);
end
yline(Hsill, 'r--', 'sill');
set(gca, 'YDir', 'reverse'); ylim([0 400]);
xlabel('Shelf forcing salinity f\_run.Ss'); ylabel('Depth (m)');
title('A2: shelf forcing per cast (o = deepest measurement; below = held constant)');
exportgraphics(fig, fullfile(pth.checks, 'check_forcing_A1_A2.png'), 'Resolution', 150);
fprintf('Wrote %s and check_forcing_A1_A2.png\n', out);

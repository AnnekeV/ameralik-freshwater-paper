%PREP00_RUNOFF_USED_IN_RUNS  Recover the monthly runoff that the paper's model runs used.
%   run('src/preprocessing/prep00_runoff_used_in_runs.m')
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2026-10-21
%
%   Why this file exists: the model runs (2026-05-19) were forced with RACMO runoff
%   CSVs made on 2025-11-14. Those CSVs were overwritten on 2026-05-26 with a newer
%   RACMO version, so the input of the runs no longer existed. The runs themselves
%   still hold that forcing (f_run.Qr, hourly), and because the sweep interpolates
%   the monthly values linearly, the monthly values can be read back exactly.
%
%   In:      models/ameralik_combined_Kb1e-03_C01e+05.mat (f_run.Qr, f_run.tsurf;
%            the runoff forcing is the same in all six runs)
%            data/processed/runoff_2026-05/racmo_ameralik_gic_runoff_2015_2020.csv
%            (only for the monthly time stamps, which both RACMO versions share)
%   Out:     data/processed/runoff_2025-11/racmo_ameralik_total_runoff_2018_2019.csv
%            total runoff (ice sheet + ice caps + tundra), m3/s, one value per month
%   Method:  22 of the 24 monthly values sit exactly on an hour of f_run.tsurf and are
%            read directly. The other 2 fall in gaps of the hourly air-temperature
%            series; they follow from the straight line between the previous monthly
%            value and the last hour before the gap.
%   Checked: rebuilding f_run.Qr from the written values with the sweep's own
%            interpolation must give exactly the archived forcing; otherwise this
%            script stops without writing.

clear; close all;
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();

run = load(fullfile(pth.models, 'ameralik_combined_Kb1e-03_C01e+05.mat'), 'f_run');
ts = run.f_run.tsurf;  q = run.f_run.Qr;

T = readtable(fullfile(pth.data, 'processed', 'runoff_2026-05', 'racmo_ameralik_gic_runoff_2015_2020.csv'), ...
              'VariableNamingRule', 'preserve');
T = T(year(T.time) == 2018 | year(T.time) == 2019, :);
tn = datenum(T.time(:)).';                        % monthly time stamps, as in the sweep
assert(numel(tn) == 24, 'Expected 24 monthly values for 2018-2019, found %d', numel(tn));

% 1. monthly values that lie exactly on an hour of the forcing
v = nan(size(tn));
for k = 1:numel(tn)
    i = find(abs(ts - tn(k)) < 1e-9, 1);
    if ~isempty(i), v(k) = q(i); end
end
fprintf('%d of %d monthly values read directly\n', nnz(~isnan(v)), numel(v));

% 2. the others: from the line between the previous monthly value and the last hour before the gap
for k = find(isnan(v))
    assert(k > 1 && ~isnan(v(k-1)), 'Cannot solve month %d: previous value unknown', k);
    j = find(ts > tn(k-1) & ts < tn(k), 1, 'last');
    v(k) = v(k-1) + (q(j) - v(k-1)) * (tn(k) - tn(k-1)) / (ts(j) - tn(k-1));
    fprintf('  %s solved from %s\n', datestr(tn(k), 'yyyy-mm-dd'), datestr(ts(j), 'yyyy-mm-dd HH:MM'));
end

% 3. check: the sweep's interpolation (run_ameralik_sweep.m) must give back the archived forcing.
%    The solved values can be off by rounding (~1e-14); try the neighbouring doubles
%    (a few units in the last place) and keep the one that reproduces the forcing exactly.
dt_rn = median(diff(tn));
rebuild = @(v) interp1([tn(1)-dt_rn, tn, tn(end)+dt_rn], [v(1), v, v(end)], ts, 'linear');
solved = find(abs(arrayfun(@(t) min(abs(ts - t)), tn)) >= 1e-9);
for k = solved
    seg = ts > tn(max(k-1, 1)) & ts < tn(min(k+1, numel(tn)));   % hours influenced by month k
    best = v(k);  bestErr = inf;
    for n = -64:64
        vk = v;  vk(k) = v(k) + n * eps(v(k));
        e = max(abs(rebuild(vk) - q) .* seg);
        if e < bestErr, best = vk(k); bestErr = e; end
    end
    fprintf('  %s: adjusted by %d ulp, error on its segments %g\n', datestr(tn(k), 'yyyy-mm-dd'), round((best - v(k)) / eps(v(k))), bestErr);
    v(k) = best;
end
qr = rebuild(v);
err = max(abs(qr - q));
fprintf('max |rebuilt - archived f_run.Qr| = %g m3/s\n', err);
assert(err == 0, 'Rebuilt runoff differs from the archived forcing; nothing written.');

% 4. write, with full double precision so the sweep reads exactly these numbers
outDir = fullfile(pth.data, 'processed', 'runoff_2025-11');
if ~exist(outDir, 'dir'), mkdir(outDir); end
out = fullfile(outDir, 'racmo_ameralik_total_runoff_2018_2019.csv');
fid = fopen(out, 'w');
fprintf(fid, '# Total RACMO runoff into Ameralik (GrIS + GIC + tundra), m3/s, as used by the model runs of 2026-05-19\n');
fprintf(fid, '# (RACMO CSVs of 2025-11-14). Recovered from f_run.Qr in ameralik_combined_Kb1e-03_C01e+05.mat by\n');
fprintf(fid, '# src/preprocessing/prep00_runoff_used_in_runs.m; rebuilding f_run.Qr from these values gives max |diff| = 0.\n');
fprintf(fid, 'time,runoff_m3_s\n');
for k = 1:numel(tn)
    fprintf(fid, '%s,%.17g\n', datestr(tn(k), 'yyyy-mm-dd HH:MM:SS'), v(k));
end
fclose(fid);
fprintf('Wrote %s\n', out);

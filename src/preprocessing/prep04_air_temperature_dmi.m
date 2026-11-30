%PREP04_AIR_TEMPERATURE_DMI  DMI station 4250 (Nuuk) -> processed hourly air temperature 2018-2019.
%   run('src/preprocessing/prep04_air_temperature_dmi.m')
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2026-11-30
%
%   Why this file exists: the raw DMI station file (425000.csv, 1958 onwards, all
%   variables, 24 MB) is not in the Zenodo record. The model and Fig. 3 only need the
%   hourly air temperature of 2018-2019, so the record holds that subset instead, and
%   the code uses it whenever the raw file is not there.
%
%   In:      data/external/DMI/425000.csv  (DMI station 4250, Nuuk; column 101 = dry-bulb
%            air temperature, degC at 0.1 degC resolution; hours in UTC)
%            models/ameralik_combined_*.mat (only to check the result, see below)
%   Out:     data/processed/dmi_4250_nuuk_air_temperature_2018_2019.csv
%            columns time_utc (yyyy-MM-dd HH:mm:ss, UTC), air_temperature_degC;
%            one row per hour in the raw file (missing hours stay missing, as in the runs)
%   Method:  the raw file is read exactly as run_ameralik_sweep.m reads it.
%   Checked: before writing, the times and temperatures must equal the forcing saved
%            in every archived run (f_run.tsurf, f_run.Ta); after writing, the file is
%            read back as the sweep reads it and must give the same numbers again.
%            Otherwise the script stops without leaving a file.

clear; close all;
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();

% 1. read the raw file as run_ameralik_sweep.m does
raw = fullfile(pth.data, 'external', 'DMI', '425000.csv');
assert(isfile(raw), 'prep04:noRaw', 'Raw DMI file not found: %s', raw);
T = readtable(raw, 'Delimiter', ';', 'ReadVariableNames', true, 'VariableNamingRule', 'preserve');
T.Properties.VariableNames{'Hour(utc)'} = 'Hour_utc';
T.Properties.VariableNames{'101'}       = 'temperature';
T.time = datetime(T.Year, T.Month, T.Day, T.Hour_utc, 0, 0);
T = T(year(T.time) == 2018 | year(T.time) == 2019, :);
tsurf = datenum(T.time).';
Ta    = T.temperature.';
fprintf('%d hourly values 2018-2019 (%d hours missing)\n', numel(Ta), 2*365*24 - numel(Ta));

% 2. must equal the forcing of every archived run
runs = dir(fullfile(pth.models, 'ameralik_combined_*.mat'));
assert(~isempty(runs), 'prep04:noRuns', 'No model runs in %s to check against', pth.models);
for k = 1:numel(runs)
    r = load(fullfile(runs(k).folder, runs(k).name), 'f_run');
    assert(isequaln(tsurf, r.f_run.tsurf) && isequaln(Ta, r.f_run.Ta), 'prep04:mismatch', ...
           'Air temperature differs from the forcing in %s; nothing written', runs(k).name);
end
fprintf('identical to f_run.tsurf and f_run.Ta in all %d archived runs\n', numel(runs));

% 3. write to a temporary file, read it back as the sweep does, then move into place
outDir = fullfile(pth.data, 'processed');
if ~exist(outDir, 'dir'), mkdir(outDir); end
out = fullfile(outDir, 'dmi_4250_nuuk_air_temperature_2018_2019.csv');
tmp = fullfile(outDir, 'dmi_4250_nuuk_air_temperature_2018_2019_tmp.csv');
fid = fopen(tmp, 'w');
fprintf(fid, '# Hourly dry-bulb air temperature, DMI station 4250 (Nuuk), 2018-2019. Danish Meteorological Institute.\n');
fprintf(fid, '# Subset of 425000.csv (column 101, dry-bulb temperature, degC, 0.1 degC resolution); time in UTC.\n');
fprintf(fid, '# Hours missing in the DMI file are missing here too. Made by src/preprocessing/prep04_air_temperature_dmi.m;\n');
fprintf(fid, '# identical to the air-temperature forcing (f_run.Ta) of the archived model runs.\n');
fprintf(fid, 'time_utc,air_temperature_degC\n');
for k = 1:numel(Ta)
    fprintf(fid, '%s,%.15g\n', datestr(T.time(k), 'yyyy-mm-dd HH:MM:SS'), Ta(k));
end
fclose(fid);

B = readtable(tmp, 'CommentStyle', '#', 'VariableNamingRule', 'preserve');   % as run_ameralik_sweep.m
ok = isequaln(datenum(B.time_utc).', tsurf) && isequaln(B.air_temperature_degC.', Ta);
if ~ok
    delete(tmp);
    error('prep04:readback', 'Read-back of the written file differs from the raw data; nothing written');
end
movefile(tmp, out);
fprintf('Wrote %s\n', out);

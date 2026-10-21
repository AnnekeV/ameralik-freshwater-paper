%PREP03_FJORD_PROFILES_AM5  AM5 CTD record -> depth x time matrices of T, S and density.
%   run('src/preprocessing/prep03_fjord_profiles_am5.m')
%
%   Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
%                 glacial fjord revealed by observations paired with a
%                 reduced-physics model. JGR: Oceans (submitted).
%   Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
%   Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
%                 Sea Research; Utrecht University (IMAU)
%   Last worked on: 2025-11-27 (open_Ameralik_AM5_ctd.m)
%
%   Why this file exists: every model-observation comparison in the paper, and the
%   model's initial state (mean winter profile), use the AM5 observations in one
%   struct on a 1-m depth grid: potential temperature, salinity, potential density.
%
%   In:      data/interim/AM5_no_duplicates.csv   (from prep02)
%   Out:     data/interim/Ameralik_AM5.mat with struct AM5:
%              T, S, rho      depth x time (potential temperature degC, practical
%                             salinity, potential density kg/m3, all at p = 0)
%              depths, dates  1-m depth grid, cast dates
%              T_init, S_init, rho_init   mean of Nov-Feb casts (model initial state)
%   Assumes: TEOS-10 at 64N 51W; in situ temperature converted to potential temperature.
%   Needs:   GSW-TEOS10 3.06 (found by src/paths.m)
%   Checked: output compared with the Ameralik_AM5.mat used by the paper (see the commit
%            that added this file)
%
%   Converted from fjordrpm/ameralik_nuup_kangerlua/open_Ameralik_AM5_ctd.m (Anneke Vries,
%   last worked on 2025-11-27): the part up to saving AM5, code unchanged except for paths.
%   The plots after it, two print-outs and the savepath call (which changed the MATLAB path
%   permanently) are left out.

addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();   % also puts GSW on the path

% File path
filename = fullfile(pth.data, 'interim', 'AM5_no_duplicates.csv');

% Read the table
data = readtable(filename);

% Convert date/time to datetime array
time = datetime(data.time, 'InputFormat', 'yyyy-MM-dd');
t_start = datetime(2013,1,1);
days_since = datenum(time) - datenum(t_start);
data.days_since = days_since;

% ---------------------------
% 1. Extract unique times and depths
% ---------------------------
unique_times  = unique(data.time);
unique_depths = unique(data.Depth);  % 1-m spacing assumed

nd = length(unique_depths);
nt = length(unique_times);

% ---------------------------
% 2. Initialize matrices
% ---------------------------
T3D_Am = NaN(nd, 1, nt);
S3D_Am = NaN(nd, 1, nt);

% ---------------------------
% 3. Fill matrices
% ---------------------------
for ti = 1:nt
    this_time = unique_times(ti);
    idx_t = data.time == this_time;
    data_t = data(idx_t,:);

    stname = "AM5";
    depth = data_t.Depth;
    temp  = data_t.Temperature;
    sal   = data_t.Salinity;
    [~, row_idx] = ismember(depth, unique_depths);
    T3D_Am(row_idx, 1, ti) = temp;
    S3D_Am(row_idx, 1, ti) = sal;
end

% ---------------------------
% 4. Potential temperature and potential density (TEOS-10)
% ---------------------------
lon = -51;
lat = 64;
pref = 0;

% Convert SP -> Absolute Salinity
SA = gsw_SA_from_SP(S3D_Am, pref, lon, lat);

% Convert in situ temperature -> Conservative Temperature
CT = gsw_CT_from_t(SA, T3D_Am, pref);

% Calculate potential density referenced to 0 dbar
rho_theta = gsw_rho(SA, CT, pref);

% Potential temperature from Conservative Temperature
theta = gsw_pt_from_CT(SA, CT);

% ---------------------------
% 5. Collect in one struct and save
% ---------------------------
AM5 = struct();

AM5.T     = squeeze(theta(:, 1, :));       % depth × time
AM5.S     = squeeze(S3D_Am(:, 1, :));      % depth × time
AM5.rho   = squeeze(rho_theta(:, 1, :));   % depth × time
AM5.depths = unique_depths;
AM5.dates  = unique_times;

% Initial winter conditions for AM5 only
inWinter = (month(unique_times) > 10) | (month(unique_times) < 3);
AM5.T_init   = mean(AM5.T(:, inWinter), 2, 'omitnan');
AM5.S_init   = mean(AM5.S(:, inWinter), 2, 'omitnan');
AM5.rho_init = mean(AM5.rho(:, inWinter), 2, 'omitnan');

AM5.stationName  = "AM5";   % optional label

saveFolder = fullfile(pth.data, 'interim');
save(fullfile(saveFolder,'Ameralik_AM5.mat'), 'AM5');
fprintf('Wrote %s (%d casts, %d depths)\n', fullfile(saveFolder, 'Ameralik_AM5.mat'), nt, nd);

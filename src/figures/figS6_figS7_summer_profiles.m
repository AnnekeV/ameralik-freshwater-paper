% This script imports multiple simulations and compares CTD profiles 
% for different, either with shelf profiles or with observations
% Fig S1  in manuscript currently showing upper layer ctd profiles for
% shelf and inner fjord and mulitple


%% ----------------- Load simulations and observations -----------------

sims = {
    % load('ameralik_combined_Kb1e-05_C01e+04.mat', 's').s, 
    % load('ameralik_combined_Kb1e-05_C01e+05.mat', 's').s, 
    % load('ameralik_combined_Kb1e-04_C01e+04.mat', 's').s, 
    % load('ameralik_combined_Kb1e-04_C01e+05.mat', 's').s, 
    % load('ameralik_combined_Kb1e-03_C01e+04.mat', 's').s, 
    load('ameralik_combined_Kb1e-03_C01e+05.mat', 's').s,
    };
simNames = {
    % 'Low mix - Low shelfX',
    % 'Low mix - High shelfX',
    % 'High mix - Low shelfX', 
    % 'High mix - High shelfX',
    %   'Very high mix - Low ShelfX',
    'Very high mix - High ShelfX',
    };

% Load Ameralik observation structures
saveFolder = '/Users/annek/Library/CloudStorage/OneDrive-SharedLibraries-NIOZ/PhD Anneke Vries - General/fjord_modelling_ameralik/data/interim';
load(fullfile(saveFolder,'Ameralik_AM5.mat'));
load(fullfile(saveFolder,'Ameralik_mean_daily.mat'));


%% ----------------- Plot: Compare obs vs multiple model runs -----------------

% Optional: define tile layout [nRows nCols]
tileShape = [3 6]; % adjust based on number of observation dates

fig = plotCompareObsModelProfilesMultiple(AM5, sims, simNames, tileShape,[0,6 ],[ 25 34], [datetime(2019,5,6), datetime(2019,11,1)]) ;


% Save figure
folder_fig = '/Users/annek/Library/CloudStorage/OneDrive-SharedLibraries-NIOZ/PhD Anneke Vries - General/fjord_modelling_ameralik/figures/';
saveFolder_ts = fullfile(folder_fig,'comparison_obs_model_CTD_all');
base = fullfile(saveFolder_ts,'ObsModelShelfProfiles_comparison19');
% savenameS = sprintf('%s_very_high_mixing_50m.png', base);


% target size in inches and DPI
width_in = 15;
height_in = 12; 
dpi = 300;

fig.Units = 'inches';
fig.Position(3:4) = [width_in height_in];

% export with exact size
% exportgraphics(fig, savenameS, Units="inches", Width=width_in, Height=height_in, Resolution=dpi)

%% ----------------- B3 2026-10-21: summer profile figures S2 (2018) / S3 (2019) -----------------
% Year switch for the supplement figures: temperature row (a-c) above salinity
% row (d-f) at three summer casts, high and very high mixing (both C0 = 1e5).
% Layout, dates, runs and axis limits follow the published FigS2/FigS3 PNGs
% (whose generating code was not saved); salinity label without "(PSU)".
if ~exist('SUMMER_YEAR', 'var'), SUMMER_YEAR = 2019; end   % 2018 -> Fig. S2, 2019 -> Fig. S3 (set before running to switch)
sfxS = '';                     % file-name suffix; was '_v2' while checking the new figures
summerDates = struct('y2018', [datetime(2018,6,28) datetime(2018,8,20) datetime(2018,9,4)], ...
                     'y2019', [datetime(2019,7,14) datetime(2019,8,9)  datetime(2019,9,9)]);
summerRuns  = {load('ameralik_combined_Kb1e-04_C01e+05.mat', 's').s, ...
               load('ameralik_combined_Kb1e-03_C01e+05.mat', 's').s};
summerKeys  = {'High mix - High shelfX', 'Very high mix - High ShelfX'};   % keys in colors_ameralik
summerNames = {'High mixing', 'Very high mixing'};
figS = plotSummerProfiles(AM5, summerRuns, summerKeys, summerNames, ...
                          summerDates.(sprintf('y%d', SUMMER_YEAR)), [0 7], [25 34]);
sNum = struct('y2018', 'FigS2', 'y2019', 'FigS3');
saveS = fullfile(saveFolder_ts, sprintf('%s_ObsModelShelfProfiles_comparison%02d_summer%s.png', ...
                 sNum.(sprintf('y%d', SUMMER_YEAR)), mod(SUMMER_YEAR, 100), sfxS));
exportgraphics(figS, saveS, 'Resolution', 280);
fprintf('Saved %s\n', saveS);

function fig = plotSummerProfiles(Am, sims, colorKeys, names, dates, xlimT, xlimS)
% Two rows (T, S) x numel(dates) columns; obs solid black, shelf dotted black,
% model runs dashed in their colors_ameralik colour. Upper 50 m only.
colors = colors_ameralik;
fs = 12;
fig = figure('Units','inches','Position',[1 1 7 5.7]);
tlo = tiledlayout(2, numel(dates), 'TileSpacing','compact', 'Padding','compact');
letters = 'abcdef';
for row = 1:2
    for c = 1:numel(dates)
        [dmin, idx] = min(abs(Am.dates - dates(c)));
        assert(dmin < days(1), 'No AM5 cast within 1 day of %s', datestr(dates(c)));
        ax = nexttile(tlo, (row-1)*numel(dates) + c); hold(ax,'on');
        if row == 1, obs = Am.T(:,idx); else, obs = Am.S(:,idx); end
        hO = plot(ax, obs, Am.depths, 'k', 'LineWidth', 1.5, 'DisplayName', 'Observations');
        for k = 1:numel(sims)
            sd = datetime(sims{k}.t, 'ConvertFrom', 'datenum');
            [~, j] = min(abs(sd - Am.dates(idx)));
            if k == 1
                if row == 1, sh = sims{k}.Ts(:,j); else, sh = sims{k}.Ss(:,j); end
                hS = plot(ax, sh, -sims{k}.z, 'k:', 'LineWidth', 1.5, 'DisplayName', 'Shelf');
            end
            if row == 1, m = sims{k}.T(:,j); else, m = sims{k}.S(:,j); end
            hM(k) = plot(ax, m, -sims{k}.z, '--', 'LineWidth', 1.5, ...
                         'Color', colors.simColors(colorKeys{k}), 'DisplayName', names{k}); %#ok<AGROW>
        end
        set(ax, 'YDir','reverse', 'FontSize', fs, 'Box','off', 'TickDir','out');
        grid(ax,'on'); ylim(ax, [0 50]);
        text(ax, 0.04, 0.95, sprintf('(%s)', letters((row-1)*numel(dates) + c)), 'Units','normalized', ...
             'FontSize', fs, 'FontWeight','bold', 'VerticalAlignment','top');
        if row == 1
            xlim(ax, xlimT); xlabel(ax, 'Temperature (°C)');
            title(ax, datestr(Am.dates(idx), 'dd mmm yy'), 'FontSize', fs+1);
        else
            xlim(ax, xlimS); xlabel(ax, 'Salinity');
        end
        if c == 1, ylabel(ax, 'Depth (m)'); end
        if row == 1 && c == 1   % one legend row below the whole figure (inside panels it covers lines)
            lg = legend(ax, [hO hS hM], 'Orientation','horizontal', 'Box','off', 'FontSize', fs-1);
            lg.Layout.Tile = 'south';
        end
    end
end
end

function fig = plotCompareObsModelProfilesMultiple(Ameralik_mean, sims, simNames, tileShape, xlimT, xlimS, timespan)
% PLOTCOMPAREOBSMODELPROFILES Compare obs and multiple model runs per date.
%
% Each tile corresponds to one observation date (2 panels: T & S).
%
% INPUTS:
%   Ameralik_mean - struct with fields: T, S, depths, dates, nProfilesperdate
%   sims          - cell array of model structs with fields T, S, z, t
%   simNames      - cell array of names for each model run
%   tileShape     - optional [nRows nCols] for tiled layout
%   xlimT         - optional [min max] limits for Temperature axis
%   xlimS         - optional [min max] limits for Salinity axis
%
% OUTPUT:
%   fig           - figure handle
colors = colors_ameralik;
simColors = colors.simColors;


if nargin < 3 || isempty(simNames)
    simNames = arrayfun(@(k) sprintf('Sim%d', k), 1:numel(sims), 'UniformOutput', false);
end

% Optional xlim calculation if not provided
if nargin < 5 || isempty(xlimT)
    xlimT = [min(Ameralik_mean.T(~isnan(Ameralik_mean.T)))-1, ...
             max(Ameralik_mean.T(~isnan(Ameralik_mean.T)))+1];
end
if nargin < 6 || isempty(xlimS)
    xlimS = [min(Ameralik_mean.S(~isnan(Ameralik_mean.S)))-0.5, ...
             max(Ameralik_mean.S(~isnan(Ameralik_mean.S)))+0.5];
end

% Convert model times to datetime
for k = 1:numel(sims)
    sims{k}.date = datetime(sims{k}.t,'ConvertFrom','datenum');
end

obs_dates = Ameralik_mean.dates;
obs_dates_in_timespan = (obs_dates>timespan(1) ) &  (obs_dates<timespan(2) );

% Valid observation dates
obsIdx = find(obs_dates_in_timespan);
nDates = numel(obsIdx);

% Default tile layout = one column
if nargin < 4 || isempty(tileShape)
    tileShape = [nDates 1];
end

fig = figure('Name','Obs vs Model Comparison','Units','normalized','Position',[0.1 0.1 0.8 0.8]);
tlo = tiledlayout(tileShape(1), tileShape(2), 'TileSpacing','compact','Padding','compact');

for i = 1:nDates
    idx = obsIdx(i);

    % -----------------------------
    % Temperature tile
    % -----------------------------
    % Temperature tile
    axT = nexttile; hold(axT,'on');

    plot(axT, Ameralik_mean.T(:,idx), Ameralik_mean.depths, 'k','LineWidth',1.5,'DisplayName','Obs');

    s_idx_date = findClosestDate(sims{k}.date, obs_dates(idx));
    plot(axT, sims{k}.Ts(:, s_idx_date),-sims{k}.z, 'k:', 'LineWidth', 1.5, 'DisplayName', 'Shelf');

    % Plot all model runs, first fjord than shelf
    for k = 1:numel(sims)
        plot(axT, sims{k}.T(:, s_idx_date), -sims{k}.z, '--', 'LineWidth', 1.5, 'DisplayName', simNames{k},  'Color', simColors(simNames{k}) );
    end

    grid(axT,'on'); xlabel(axT,'Temperature (°C)'); ylabel(axT,'Depth (m)');
    xlim(axT, xlimT);
    title(axT, datestr(obs_dates(idx)));


    % -----------------------------
    % Salinity tile
    % -----------------------------

    % Salinity tile
    axS = nexttile; hold(axS,'on');
    plot(axS, Ameralik_mean.S(:,idx), Ameralik_mean.depths, 'k','LineWidth',1.5,'DisplayName','Obs');
    plot(axS, sims{k}.Ss(:, s_idx_date),-sims{k}.z, 'k:', 'LineWidth', 1.5, 'DisplayName', 'Shelf');
    
    % All model runs
    for k = 1:numel(sims)
        plot(axS, sims{k}.S(:, s_idx_date), -sims{k}.z, '--', 'LineWidth', 1.5, 'DisplayName', simNames{k}, 'Color', simColors(simNames{k}) );
    end

    grid(axS,'on'); xlabel(axS,'Salinity (PSU)'); yticklabels(axS, {});
    xlim(axS, xlimS);
    linkaxes([axS axT],'y');
    ylim(axS, [0 50]);


    % Optional: number of observations
    if isfield(Ameralik_mean,'nProfilesperdate') && length(Ameralik_mean.nProfilesperdate) >= idx
        n_profiles = Ameralik_mean.nProfilesperdate(idx);
        title(axS, sprintf('N obs = %d', n_profiles));
    end

    if i == nDates
        legend(axS,'Location', 'South'); 
    end


end

% Reverse y-direction for all axes in the figure
allAxes = findall(gcf, 'Type', 'axes');
set(allAxes, 'YDir', 'reverse');

end

%% ------------------ Helper function ------------------
function idx = findClosestDate(dates, target)
[~, idx] = min(abs(dates - target));
end


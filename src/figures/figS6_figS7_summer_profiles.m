% figS6_figS7_summer_profiles.m  -  Figs. S6, S7: T and S profiles in summer 2018 / 2019 (set SUMMER_YEAR)
%   Author:  Anneke Vries  |  last worked on: 2026-10-21
%   Aim:     show when the surface at AM5 becomes fresher than the shelf, observed and modelled
%   In:      models/ameralik_combined_Kb1e-0{3,4}_C01e+05.mat, data/interim/Ameralik_AM5.mat (+ GF3 shelf profile in the run)
%   Out:     reports/figures/figS6_summer_profiles_2018.png, figS7_summer_profiles_2019.png
%
% This script imports multiple simulations and compares CTD profiles 
% for different, either with shelf profiles or with observations
% Fig S1  in manuscript currently showing upper layer ctd profiles for
% shelf and inner fjord and mulitple


%% ----------------- Load simulations and observations -----------------
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();   % data, model runs, output folders; sets the MATLAB path

% Load Ameralik observation structures
saveFolder = fullfile(pth.data, 'interim');
load(fullfile(saveFolder,'Ameralik_AM5.mat'));
% (Ameralik_mean_daily.mat was loaded here but never used; dropped)


saveFolder_ts = pth.figures;

%% ----------------- B3 2026-10-21: summer profile figures S2 (2018) / S3 (2019) -----------------
% Year switch for the supplement figures: temperature row (a-c) above salinity
% row (d-f) at three summer casts, high and very high mixing (both C0 = 1e5).
% Layout, dates, runs and axis limits follow the published FigS2/FigS3 PNGs
% (whose generating code was not saved); salinity label without "(PSU)".
if ~exist('SUMMER_YEAR', 'var'), SUMMER_YEAR = 2019; end   % 2018 -> Fig. S2, 2019 -> Fig. S3 (set before running to switch)
sfxS = '';                     % file-name suffix; was '_v2' while checking the new figures
summerDates = struct('y2018', [datetime(2018,6,28) datetime(2018,8,20) datetime(2018,9,4)], ...
                     'y2019', [datetime(2019,7,14) datetime(2019,8,9)  datetime(2019,9,9)]);
summerRuns  = {load(fullfile(pth.models, 'ameralik_combined_Kb1e-04_C01e+05.mat'), 's').s, ...
               load(fullfile(pth.models, 'ameralik_combined_Kb1e-03_C01e+05.mat'), 's').s};
summerKeys  = {'High mix - High shelfX', 'Very high mix - High ShelfX'};   % keys in colors_ameralik
summerNames = {'High mixing', 'Very high mixing'};
figS = plotSummerProfiles(AM5, summerRuns, summerKeys, summerNames, ...
                          summerDates.(sprintf('y%d', SUMMER_YEAR)), [0 7], [25 34]);
sNum = struct('y2018', 'figS6', 'y2019', 'figS7');
saveS = fullfile(saveFolder_ts, sprintf('%s_summer_profiles_%d%s.png', ...
                 sNum.(sprintf('y%d', SUMMER_YEAR)), SUMMER_YEAR, sfxS));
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
            xticks(ax, 0:2:6);    % fixed ticks as in the paper (automatic ticks depend on the axes width)
            title(ax, datestr(Am.dates(idx), 'dd mmm yy'), 'FontSize', fs+1);
        else
            xlim(ax, xlimS); xlabel(ax, 'Salinity');
            xticks(ax, 26:2:34);  % fixed ticks as in the paper
        end
        if c == 1, ylabel(ax, 'Depth (m)'); end
        if row == 1 && c == 1   % one legend row below the whole figure (inside panels it covers lines)
            lg = legend(ax, [hO hS hM], 'Orientation','horizontal', 'Box','off', 'FontSize', fs-1);
            lg.Layout.Tile = 'south';
        end
    end
end
end

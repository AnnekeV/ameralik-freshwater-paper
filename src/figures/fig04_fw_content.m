% fig04_fw_content.m  -  Fig. 4: freshwater content per depth range, model vs AM5
%   Author:  Anneke Vries  |  last worked on: 2026-06-08
%   Aim:     reproduce observed FW content (0-50, 50-200, 200-500 m) at AM5 with the model (Kb = 1e-4, 1e-3)
%   In:      models/ameralik_combined_Kb1e-0{3,4}_C01e+05.mat, data/interim/Ameralik_AM5.mat
%   Out:     reports/figures/fig04_fw_content.pdf
%   (The plotting function used to be at the top of this file, which made MATLAB treat it as a
%    function file; it is now a local function at the end. Code unchanged.)

addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();   % data, model runs, output folders; sets the MATLAB path

sims = {
    % load('ameralik_combined_Kb1e-05_C01e+04.mat', 's').s, 
    % load('ameralik_combined_Kb1e-05_C01e+05.mat', 's').s, 
    % load('ameralik_combined_Kb1e-04_C01e+04.mat', 's').s, 
    load(fullfile(pth.models, 'ameralik_combined_Kb1e-04_C01e+05.mat'), 's').s, 
    % load('ameralik_combined_Kb1e-03_C01e+04.mat', 's').s, 
         % load('ameralik_combined_Kb1e-04_C01e+05_tidal.mat', 's').s, 

    load(fullfile(pth.models, 'ameralik_combined_Kb1e-03_C01e+05.mat'), 's').s,
     % load('ameralik_combined_Kb1e-03_C01e+05_2019_only.mat', 's').s,
     % load('ameralik_combined_Kb1e-03_C01e+05_2019_FW_for_2018_shelf').s,
     % load('ameralik_combined_Kb1e-03_C01e+05_2018_shelf_for_2019').s,    
     % load('ameralik_combined_Kb1e-03_C01e+05_double_runoff').s,  
     % load('ameralik_combined_Kb1e-03_C01e+04_double_runoff').s,  
     %    load('ameralik_combined_Kb1e-04_C01e+04_subglacial').s,
     % load('ameralik_combined_Kb1e-03_C01e+05_subglacial').s,
     % load('ameralik_combined_Kb1e-03_C01e+04_subglacial').s,

    };
simNames = {
    % 'Low mix - Low shelfX',
    % 'Low mix - High shelfX',
    % 'High mix - Low shelfX', 
        'K_b = 10^{-4} m^2 s^{-1}', %'High mix - High shelfX',
      % 'Very high mix - Low ShelfX',
           % 'High mix tidal - High shelf' ,
        'K_b = 10^{-3} m^2 s^{-1}', %'Very high mix - High ShelfX',
    % 'Very high mix - High ShelfX - 2019 only',
    % '2019 FW 2018 Shelf and rest',
    % '2018 Shelf for 2019',
    % 'Double runoff - Very high mix - High ShelfX',
     % % 'Double runoff - Very high mix - Low shelfX',
     %      'Subglacial - High mix - Low shelfX',
     % 'Subglacial - Very high mix - Low shelfX',
     % 'Subglacial - Very high mix - High shelfX',

    };

% Save the structure to a MAT-file
load(fullfile(pth.data, 'interim', 'Ameralik_AM5.mat'));
% (Ameralik_mean_daily.mat was loaded here but never used; dropped)


depth_ranges = [
    % 0 5;
                % 0 5;
                0 50;
                % 50 200;
                50 200;
                200 500;
                ];

Sref = 33.4;

close all;

fig = plotFWcontentByDepthRange( ...
    AM5, sims, Sref, depth_ranges, ...
    'FW Content Comparison', simNames, [3 1]);
savenameS =  fullfile(pth.figures, 'fig04_fw_content.pdf');
saveFigure(fig, savenameS, 6,6);

%% ------------------ Local function ------------------
function fig = plotFWcontentByDepthRange(Am, sims, Sref, depth_ranges, titleStr, simNames, tileShape)
% Plot FW content per depth range in configurable subplot tile layout
% Example tileShape:
%   [4 1] -> single column (default)
%   [2 2] -> 2 columns, 2 rows (for 4 panels)
%
% - Only bottom row has x-labels
% - Legend placed in last subplot
% - Fjord simulations dashed color lines
% - Observations solid black with markers

    colors = colors_ameralik();  % returns the combined map
    simColors = colors.simColors;
    lsHIGH = colors.ls.HIGH; 
    lsVHIGH = colors.ls.VHIGH;
    lsOBS = colors.ls.OBS;

    if nargin < 6 || isempty(simNames)
        simNames = arrayfun(@(k) sprintf('Sim%d', k), 1:numel(sims), 'UniformOutput', false);
    end

    nDepths = size(depth_ranges,1);

    % Default tile layout = one column
    if nargin < 7 || isempty(tileShape)
        tileShape = [nDepths 1];
    end

    if prod(tileShape) < nDepths
        warning('tileShape has fewer tiles than depth ranges. Expanding rows.');
        tileShape = [nDepths 1];
    end

    nSims = numel(sims);

    fig = figure('Name', titleStr,'Position',[100 100 900 800]);

    tlo = tiledlayout(tileShape(1), tileShape(2), 'TileSpacing','compact','Padding','compact');

    % Nested FW content calculation
    function FW = fw_content(S, z, H0, Sref, min_depth, max_depth)
        layers = find(abs(z) > min_depth & abs(z) < max_depth);
        FW = sum(((Sref - S(layers,:)) ./ Sref) .* H0(layers), 1);
    end

    % Observations preprocessing
    if ~isempty(Am)
        Am.dz = diff([0; Am.depths]);
        valid = ~all(isnan(Am.S),1);
        Am.dates = Am.dates(valid);
        Am.S = Am.S(:,valid);
    end

    for k = 1:nDepths
        ax = nexttile; 
        hold on;
        % Create depth range label
        drLabel = sprintf('%d–%d m', depth_ranges(k,1), depth_ranges(k,2));
        
        % Add a), b), c), ... depending on k
        letter = char('a' + k - 1);  % 'a' for k=1, 'b' for k=2, etc.
        drLabel = sprintf('(%s) %s', letter, drLabel);
        % Plot fjord content from each simulation
        for sIdx = 1:nSims
        
        if contains(simNames{sIdx}, "Very high") || contains(simNames{sIdx}, "10^{-3}")
            lineStyle = lsVHIGH;
        elseif contains(simNames{sIdx}, "High") || contains(simNames{sIdx}, "10^{-4}")
            lineStyle = lsHIGH;
        else
            lineStyle = '-.';
        end

            s = sims{sIdx};
            s.date = datetime(s.t,'ConvertFrom','datenum');
            FW_fjord = fw_content(s.S, s.z, s.H, Sref, depth_ranges(k,1), depth_ranges(k,2));
            plot(s.date, FW_fjord, lineStyle,  'LineWidth',1.5, 'DisplayName', simNames{sIdx}, 'Color', simColors(simNames{sIdx}));
        end

        % Observations
        if ~isempty(Am)
            FW_obs = fw_content(Am.S, -Am.depths, Am.dz, Sref, depth_ranges(k,1), depth_ranges(k,2));
            plot(Am.dates, FW_obs, '-ok', 'LineWidth',1.3, 'MarkerSize',2.5, ...
                 'MarkerFaceColor','k', 'DisplayName','Observations');
        end

        xlim([datetime(2018,1,1), datetime(2020,1,1)]); ylim([ 0 4]);
        % Monthly x-ticks
        ax.XTick = datetime(2018,1,1):calmonths(1):datetime(2020,1,1);
        xtickformat('MMM');
        text(ax, 0.01, 0.99, drLabel, 'Units','normalized', ...
     'HorizontalAlignment','left', 'VerticalAlignment','top', ...
     'FontWeight','bold');
        grid off; box off;
        ylabel(ax, 'FW content (m)');
    end

    % After plotting, collect axes (in correct order)
    ax = findall(fig, 'Type', 'axes');
    ax = flip(ax);  % reorder so first tile = first axis
    
    nCols = tileShape(2);
    nAx = numel(ax);
    
    % Only bottom row x-label
    bottomAxes = ax(nAx-nCols+1 : nAx);
    for jj = 1:nAx
        if ismember(ax(jj), bottomAxes)
            xlabel(ax(jj), '');
        else
            ax(jj).XTickLabel = [];
        end
    end
    
    legend(ax(end), 'Location', 'NorthEast', 'box', 'off')  
end

% fig06_figS2_S4_density.m  -  Fig. 6 and Figs. S2-S4: density sections, observations vs model
%   Author:  Anneke Vries  |  last worked on: 2026-06-08
%   Aim:     reproduce observed density structure at AM5, deep (0-700 m) and upper 50 m, for Kb = 1e-4 and 1e-3
%   In:      models/ameralik_combined_Kb1e-0{3,4}_C01e+05.mat, data/interim/Ameralik_AM5.mat
%   Out:     fig06_density_deep_Kb1e-03.pdf (finished by hand in Illustrator for the paper),
%            figS2_density_50m_Kb1e-03.pdf, figS3_density_50m_Kb1e-04.pdf, figS4_density_deep_Kb1e-04.pdf
%
% This script makes a surfer plot of density comparin observation adn
% modelling 
% Figure 5 and Figure 6 in the manuscript

close all;
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));   % src/ (for paths.m)
pth = paths();   % data, model runs, output folders; sets the MATLAB path
load(fullfile(pth.data, 'interim', 'Ameralik_AM5.mat'));   % AM5: observations plotted below
%% Load data
% (Ameralik_mean_daily.mat was loaded here but never used; dropped)
load(fullfile(pth.models, 'ameralik_combined_Kb1e-04_C01e+05.mat'))  % tidal


%% Load data
% (Ameralik_mean_daily.mat was loaded here but never used; dropped)

folderfig = pth.figures;

densities_shallow = [23, 24, 25, 26, 26.3, 26.5, 26.6, 26.7];
densities_deep = [26, 26.3, 26.5, 26.6, 26.7];

% %% --- Run 1 ---

load(fullfile(pth.models, 'ameralik_combined_Kb1e-04_C01e+05.mat'))

fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_deep, 700, [1024.5, 1027])
% exportgraphics(fig, fullfile(folderfig,'rho_deep_Kb1e-04.png'),'Resolution',300)
exportgraphics(fig, fullfile(folderfig,'figS4_density_deep_Kb1e-04.pdf'),'Resolution',300)

fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_shallow, 50);
% exportgraphics(fig, fullfile(folderfig,'rho_shallow_Kb1e-04.png'),'Resolution',300)
exportgraphics(fig, fullfile(folderfig,'figS3_density_50m_Kb1e-04.pdf'),'Resolution',300)


%% --- Load second model ---
load(fullfile(pth.models, 'ameralik_combined_Kb1e-03_C01e+05.mat'))

fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_deep, 700);
% exportgraphics(fig, fullfile(folderfig,'rho_deep_Kb1e-03.png'),'Resolution',300)
% finished by hand in Illustrator -> reports/figures/fig06_density_deep_final.png
exportgraphics(fig, fullfile(folderfig,'fig06_density_deep_Kb1e-03.pdf'),'Resolution',300)

fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_shallow, 50);
% exportgraphics(fig, fullfile(folderfig,'rho_shallow_Kb1e-03.png'),'Resolution',300)
exportgraphics(fig, fullfile(folderfig,'figS2_density_50m_Kb1e-03.pdf'),'Resolution',300)


%% --- Load second model ---
% load('ameralik_combined_Kb1e-03_C01e+05.mat')
% 
% fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_deep, 700);
% saveFigure(fig, fullfile(folderfig,'rho_deep_Kb1e-03.pdf'), 4, 3); 


% fig = plotCompareObsModelSurfer(AM5, s, 'rho', densities_shallow, 50);
% saveFigure(fig, fullfile(folderfig,'rho_shallow_Kb1e-03.pdf')), 6, 6);
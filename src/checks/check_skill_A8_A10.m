%% check_skill_A8_A10.m
% Numbers for checks A8-A10 of STATUS-and-rerun-plan.md (2026-10-16): skill of
% modelled freshwater content (FWC) per layer vs the AM5 observations (Fig. 8).
%
%  A8: how RMSE is computed in the figure code (plain, not bias-removed), plus
%      centred RMSE and std ratio sigma_model/sigma_obs per layer and run
%  A9: what "FWC = mean +/- std" in the RMSE panels is (model across runs, per
%      FWcontentByDepthRange_Metrics_Fig9.m L964-975) next to the OBSERVED mean +/- std
%  A10: relative bias and sim/obs mean ratio, to check the 4.1 claims
%
% Same inputs, settings and code as FWcontentByDepthRange_Metrics_Fig9.m (working
% copy of 2026-10-16, including its uncommitted changes): the local functions
% computeFWtimeseries, computeFWmetrics and fw_content below are COPIED VERBATIM
% from that script (L86-127, L897-976, L1104-1106), so r, bias and plain RMSE are
% the numbers the figure plots. The extra metrics are computed separately
% (computeExtraMetrics) on the same matched daily series.
%
% Reads model output and observations read-only; writes only into this folder:
%   check_skill_A8_A10.csv, check_skill_A8_A10.png
% Run from anywhere:  matlab -batch "run('<this file>')"

clear; close all;
here     = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..'));   % src/ (for paths.m)
pth      = paths();              % data, model runs, output folders; sets the MATLAB path
modelDir = pth.models;
load(fullfile(pth.data, 'interim', 'Ameralik_AM5.mat'), 'AM5');

files = {'ameralik_combined_Kb1e-05_C01e+05.mat', 'ameralik_combined_Kb1e-04_C01e+05.mat', ...
         'ameralik_combined_Kb1e-03_C01e+05.mat', 'ameralik_combined_Kb1e-04_C01e+04.mat', ...
         'ameralik_combined_Kb1e-03_C01e+04.mat'};
simNames = {'Low mix - High Shelf Exchange', 'High mix - High Shelf Exchange', ...
            'Very high mix - High Shelf Exchange', 'High mix - Low Shelf Exchange', ...
            'Very high mix - Low Shelf Exchange'};
shortNames = {'LowMix-HighShelf', 'HighMix-HighShelf', 'vHighMix-HighShelf', ...
              'HighMix-LowShelf', 'vHighMix-LowShelf'};
sims = cellfun(@(f) load(fullfile(modelDir, f), 's').s, files, 'UniformOutput', false)';

depth_ranges = [0 5; 5 50; 50 200; 200 500];
Sref = 33.4;   % as FWcontentByDepthRange_Metrics_Fig9.m L55

fw      = computeFWtimeseries(AM5, sims, simNames, Sref, depth_ranges);
metrics = computeFWmetrics(fw);
extra   = computeExtraMetrics(fw);

% The plain RMSE recomputed in computeExtraMetrics must equal the figure's RMSE
assert(max(abs(extra.rmse(:) - metrics.rmse(:)), [], 'omitnan') < 1e-12, ...
    'RMSE recomputed on the matched series differs from computeFWmetrics');

%% Table: one row per layer x run
rows = {};
for k = 1:size(depth_ranges, 1)
    for i = 1:numel(sims)
        rows(end+1, :) = {fw.depthLabels{k}, shortNames{i}, metrics.nDays(k,i), ...
            metrics.corr(k,i), metrics.bias(k,i), 100 * metrics.bias(k,i) / extra.obsMean(k,i), ...
            extra.simMean(k,i) / extra.obsMean(k,i), metrics.rmse(k,i), extra.crmse(k,i), ...
            extra.stdRatio(k,i), extra.obsMean(k,i), extra.obsStd(k,i), extra.simMean(k,i), ...
            metrics.meanFWperSim(k,i), metrics.meanFWacross(k), metrics.stdFWacross(k)}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'layer', 'run', 'n_days', 'r', 'bias_m', 'bias_pct_of_obs_mean', ...
    'sim_over_obs_mean', 'rmse_plain_m', 'rmse_centred_m', 'std_ratio_sim_over_obs', ...
    'obs_mean_m', 'obs_std_m', 'sim_mean_matched_m', 'sim_mean_fullrun_m', ...
    'fig_label_mean_across_runs_m', 'fig_label_std_across_runs_m'});
disp(T);

% Observed mean +/- std from the raw casts (not interpolated), for the caption
fprintf('\n=== A9: Fig. 8 "FWC = mean +/- std" label (model, across 5 runs) vs observed ===\n');
for k = 1:size(depth_ranges, 1)
    o = fw.obs.FW(k,:);
    fprintf('%-10s label %.1f +/- %.1f m | observed casts %.2f +/- %.2f m (n = %d) | observed daily-matched %.2f +/- %.2f m\n', ...
        fw.depthLabels{k}, metrics.meanFWacross(k), metrics.stdFWacross(k), ...
        mean(o, 'omitnan'), std(o, 'omitnan'), sum(~isnan(o)), extra.obsMean(k,3), extra.obsStd(k,3));
end
fprintf('\nA8: figure RMSE = sqrt(mean((sim-obs).^2)) on daily-interpolated shared days (plain, NOT bias-removed);\n');
fprintf('    centred RMSE^2 = RMSE^2 - bias^2 (checked numerically: max diff %.2g m)\n', ...
    max(abs(extra.crmse(:).^2 - (metrics.rmse(:).^2 - metrics.bias(:).^2)), [], 'omitnan'));

%% Write CSV
out = fullfile(pth.checks, 'check_skill_A8_A10.csv');
fid = fopen(out, 'w');
fprintf(fid, '# FW content skill per layer/run vs AM5 observations; Sref = %.1f; metrics as FWcontentByDepthRange_Metrics_Fig9.m (working copy 2026-10-16)\n', Sref);
fprintf(fid, '# source: %s (models/), Ameralik_AM5.mat (data/interim); script: src/checks/check_skill_A8_A10.m; %s\n', ...
    strjoin(files, ', '), datestr(now, 'yyyy-mm-dd HH:MM'));
fprintf(fid, '# rmse_centred = sqrt(mean(((sim-mean(sim))-(obs-mean(obs))).^2)); std_ratio = std(sim)/std(obs), both on the matched daily series\n');
fclose(fid);
writetable(T, out, 'WriteMode', 'append', 'WriteVariableNames', true);

%% Check figure: FWC time series per layer, obs vs runs
fig = figure('Visible', 'off', 'Position', [100 100 1000 900]);
cols = lines(numel(sims));
for k = 1:size(depth_ranges, 1)
    ax = subplot(4, 1, k); hold(ax, 'on');
    for i = 1:numel(sims)
        plot(ax, fw.sims(i).dates, fw.sims(i).FW(k,:), 'Color', cols(i,:), 'DisplayName', shortNames{i});
    end
    plot(ax, fw.obs.dates, fw.obs.FW(k,:), 'ko', 'MarkerFaceColor', 'k', 'MarkerSize', 3, 'DisplayName', 'AM5 obs');
    ylabel(ax, 'FWC (m)'); title(ax, fw.depthLabels{k}); grid(ax, 'on');
    if k == 1, legend(ax, 'Location', 'eastoutside', 'FontSize', 7); end
end
exportgraphics(fig, fullfile(pth.checks, 'check_skill_A8_A10.png'), 'Resolution', 150);
fprintf('Wrote %s and check_skill_A8_A10.png\n', out);


%% =========================================================
%  NEW: extra metrics on the same matched daily series as computeFWmetrics
%% =========================================================
function ex = computeExtraMetrics(fw)
    nDepths = numel(fw.depthLabels);  nSims = numel(fw.sims);
    [ex.rmse, ex.crmse, ex.stdRatio, ex.obsMean, ex.obsStd, ex.simMean] = deal(nan(nDepths, nSims));
    for k = 1:nDepths
        tObs = datenum(fw.obs.dates);  obsFW = fw.obs.FW(k,:)';
        for sIdx = 1:nSims
            tSim = datenum(fw.sims(sIdx).dates);  simFW = fw.sims(sIdx).FW(k,:)';
            % identical matching to computeFWmetrics L918-927
            tMin = max(min(tObs), min(tSim));  tMax = min(max(tObs), max(tSim));
            tDaily = (ceil(tMin) : floor(tMax))';
            if numel(tDaily) < 3; continue; end
            o = interp1(tObs, obsFW, tDaily, 'linear', NaN);
            m = interp1(tSim, simFW, tDaily, 'linear', NaN);
            v = ~isnan(o) & ~isnan(m);
            if sum(v) < 3; continue; end
            o = o(v);  m = m(v);
            ex.rmse(k, sIdx)     = sqrt(mean((m - o).^2));
            ex.crmse(k, sIdx)    = sqrt(mean(((m - mean(m)) - (o - mean(o))).^2));
            ex.stdRatio(k, sIdx) = std(m) / std(o);
            ex.obsMean(k, sIdx)  = mean(o);   ex.obsStd(k, sIdx) = std(o);
            ex.simMean(k, sIdx)  = mean(m);
        end
    end
end


%% =========================================================
%  COPIED VERBATIM from FWcontentByDepthRange_Metrics_Fig9.m L86-127
%% =========================================================
function fw = computeFWtimeseries(Am, sims, simNames, Sref, depth_ranges)

    nDepths = size(depth_ranges, 1);
    nSims   = numel(sims);

    fw.depthLabels = arrayfun(@(k) sprintf('%d–%d m', depth_ranges(k,1), depth_ranges(k,2)), ...
                              (1:nDepths)', 'UniformOutput', false);
    fw.depth_ranges = depth_ranges;

    % --- Observations ---
    if ~isempty(Am)
        Am.dz    = diff([0; Am.depths]);
        valid    = ~all(isnan(Am.S), 1);
        Am.dates = Am.dates(valid);
        Am.S     = Am.S(:, valid);

        FW_obs = nan(nDepths, numel(Am.dates));
        for k = 1:nDepths
            FW_obs(k,:) = fw_content(Am.S, -Am.depths, Am.dz, Sref, ...
                                     depth_ranges(k,1), depth_ranges(k,2));
        end
        fw.obs.dates = Am.dates;
        fw.obs.FW    = FW_obs;
    else
        fw.obs = [];
    end

    % --- Simulations ---
    for sIdx = 1:nSims
        s      = sims{sIdx};
        s.date = datetime(s.t, 'ConvertFrom', 'datenum');

        FW_sim = nan(nDepths, numel(s.date));
        for k = 1:nDepths
            FW_sim(k,:) = fw_content(s.S, s.z, s.H, Sref, ...
                                     depth_ranges(k,1), depth_ranges(k,2));
        end
        fw.sims(sIdx).name  = simNames{sIdx};
        fw.sims(sIdx).dates = s.date;
        fw.sims(sIdx).FW    = FW_sim;
    end
end


%% =========================================================
%  COPIED VERBATIM from FWcontentByDepthRange_Metrics_Fig9.m L897-976
%% =========================================================
function metrics = computeFWmetrics(fw)

    nDepths = numel(fw.depthLabels);
    nSims   = numel(fw.sims);

    rmse     = nan(nDepths, nSims);
    rmse_rel = nan(nDepths, nSims);   % relative RMSE
    bias     = nan(nDepths, nSims);
    corr_r   = nan(nDepths, nSims);
    pval     = nan(nDepths, nSims);
    nDays    = nan(nDepths, nSims);

    for k = 1:nDepths
        if isempty(fw.obs); continue; end
        tObs  = datenum(fw.obs.dates);
        obsFW = fw.obs.FW(k,:)';

        for sIdx = 1:nSims
            tSim  = datenum(fw.sims(sIdx).dates);
            simFW = fw.sims(sIdx).FW(k,:)';

            tMin   = max(min(tObs), min(tSim));
            tMax   = min(max(tObs), max(tSim));
            tDaily = (ceil(tMin) : floor(tMax))';
            if numel(tDaily) < 3; continue; end

            obsDaily = interp1(tObs, obsFW, tDaily, 'linear', NaN);
            simDaily = interp1(tSim, simFW, tDaily, 'linear', NaN);

            valid = ~isnan(obsDaily) & ~isnan(simDaily);
            if sum(valid) < 3; continue; end

            n              = sum(valid);
            nDays(k, sIdx) = n;

            diff_v          = simDaily(valid) - obsDaily(valid);
            rmse(k, sIdx)   = sqrt(mean(diff_v.^2));
            bias(k, sIdx)   = mean(diff_v);

            % Relative RMSE = RMSE / mean observed FW content (this layer)
            obsMean = mean(obsDaily(valid), 'omitnan');
            if abs(obsMean) > 1e-9
                rmse_rel(k, sIdx) = rmse(k, sIdx) / abs(obsMean);
            end

            C               = corrcoef(obsDaily(valid), simDaily(valid));
            r               = C(1,2);
            corr_r(k, sIdx) = r;

            % Two-tailed p-value via betainc (no Statistics Toolbox needed)
            if ~isnan(r) && n > 2
                t_stat = r * sqrt((n-2) / max(1 - r^2, 1e-12));
                p_val  = betainc((n-2) / ((n-2) + t_stat^2), (n-2)/2, 0.5);
                pval(k, sIdx) = p_val;
            end
        end
    end

    metrics.depthLabels = fw.depthLabels;
    metrics.simNames    = {fw.sims.name};
    metrics.rmse        = rmse;
    metrics.rmse_rel    = rmse_rel;
    metrics.bias        = bias;
    metrics.corr        = corr_r;
    metrics.pval        = pval;
    metrics.nDays       = nDays;

    % --- Mean simulated FW content per layer -----------------------------
    % First: mean per simulation per layer (over each sim's full timeseries).
    % Then: mean and std ACROSS simulations, per layer.
    meanFWperSim = nan(nDepths, nSims);
    for k = 1:nDepths
        for sIdx = 1:nSims
            meanFWperSim(k, sIdx) = mean(fw.sims(sIdx).FW(k,:), 'omitnan');
        end
    end
    metrics.meanFWperSim = meanFWperSim;                          % nDepths x nSims
    metrics.meanFWacross = mean(meanFWperSim, 2, 'omitnan');      % nDepths x 1
    metrics.stdFWacross  = std(meanFWperSim, 0, 2, 'omitnan');    % nDepths x 1
end


%% =========================================================
%  COPIED VERBATIM from FWcontentByDepthRange_Metrics_Fig9.m L1104-1106
%% =========================================================
function FW = fw_content(S, z, H0, Sref, min_depth, max_depth)
    layers = find(abs(z) > min_depth & abs(z) < max_depth);
    FW = sum(((Sref - S(layers,:)) ./ Sref) .* H0(layers), 1);
end

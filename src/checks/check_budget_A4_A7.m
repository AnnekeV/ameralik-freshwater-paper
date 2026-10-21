%% check_budget_A4_A7.m
% Numbers for checks A4-A7 of STATUS-and-rerun-plan.md (2026-10-16): annual
% cumulative freshwater budget for the 0-50 m and 50-200 m layers, runs
% Kb = 1e-3 ("very high mixing") and Kb = 1e-4 ("high mixing"), C0 = 1e5.
%
% Same inputs, budget function and Sref as freshwater_budget_ameralik.m (the
% script behind the paper's budget figure, Fig8_Cumulative_FW_budget_solid_line.pdf):
%   - plotting_code/compute_budget.m, called unchanged
%   - Sref = 33.4 (freshwater_budget_ameralik.m L20)
%   - cumulative sums restart each calendar year, x dt (1 day) / 1e9 -> km3
% Sign convention of compute_budget: positive = into the layer.
%   FW_top  = transport through the top of the layer (zero for 0-50 m, surface)
%   FW_base = transport through the bottom of the layer
%   FW_sum  = river + shelf + top + base = net (the "Net" line in the figure)
% FW_sum's convective term is shifted by one step, so its last sample is NaN;
% cumsum uses 'omitnan' here (the figure's line simply ends one day earlier).
%
% Reads model output read-only; writes only into this folder:
%   check_budget_A4_A7.csv, check_budget_A4_A7.png
% Run from anywhere:  matlab -batch "run('<this file>')"

clear; close all;
here     = fileparts(mfilename('fullpath'));
modelDir = fileparts(here);                          % ameralik_nuup_kangerlua
repoRoot = fileparts(modelDir);                      % fjordrpm
addpath(fullfile(repoRoot, 'plotting_code'), modelDir);   % compute_budget, calculateDensity

Sref   = 33.4;
runs   = {'ameralik_combined_Kb1e-03_C01e+05.mat', 'vhigh', 1e-3;
          'ameralik_combined_Kb1e-04_C01e+05.mat', 'high',  1e-4};
layers = [0 50; 50 200];
terms  = {'FW_river', 'FW_shelf', 'FW_top', 'FW_base', 'FW_sum'};

rows = {};
cum  = struct();
for r = 1:size(runs, 1)
    m = load(fullfile(modelDir, runs{r,1}), 's', 'p');
    s = m.s;  p = m.p;
    assert(abs(p.Kb - runs{r,3}) < eps(runs{r,3}) * 10, 'Unexpected Kb in %s', runs{r,1});
    d = diff(s.t);
    assert(all(abs(d - 1) < 1e-9), 'Output in %s is not daily; cumsum x 86400 s would be wrong', runs{r,1});
    dt_sec = mean(d) * 86400;
    date   = datetime(s.t, 'ConvertFrom', 'datenum');
    yrs    = year(date);

    for L = 1:size(layers, 1)
        b   = compute_budget(s, p, layers(L,:), Sref);
        tag = sprintf('L%d_%d', layers(L,1), layers(L,2));
        for y = reshape(unique(yrs), 1, [])
            idx = yrs == y;
            ky  = sprintf('%s_%s_y%d', runs{r,2}, tag, y);
            for t = 1:numel(terms)
                c = cumsum(b.(terms{t})(idx), 'omitnan') * dt_sec / 1e9;   % km3
                cum.(ky).(terms{t}) = c;
                rows(end+1, :) = {runs{r,2}, p.Kb, y, tag, [terms{t} '_yearend'], c(end), ''}; %#ok<AGROW>
            end
            cum.(ky).date = date(idx);
            % A4: peak of the cumulative net (storage) and its date
            net = cum.(ky).FW_sum;
            [pk, ipk] = max(net);
            rows(end+1, :) = {runs{r,2}, p.Kb, y, tag, 'net_peak', pk, datestr(cum.(ky).date(ipk), 'yyyy-mm-dd')}; %#ok<AGROW>
            % Closure check: cumulative net vs change in freshwater volume of the layer
            fwb = b.FW_box(idx) / 1e9;
            dstore = fwb(end) - fwb(1);
            rows(end+1, :) = {runs{r,2}, p.Kb, y, tag, 'FWbox_change', dstore, ''}; %#ok<AGROW>
            rows(end+1, :) = {runs{r,2}, p.Kb, y, tag, 'closure_net_minus_FWbox', net(end) - dstore, ''}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'run', 'Kb', 'year', 'layer', 'quantity', 'value_km3', 'date'});

%% Print the numbers the manuscript checks need
val = @(run, y, layer, q) T.value_km3(strcmp(T.run, run) & T.year == y & strcmp(T.layer, layer) & strcmp(T.quantity, q));
vald = @(run, y, layer, q) T.date{strcmp(T.run, run) & T.year == y & strcmp(T.layer, layer) & strcmp(T.quantity, q)};
fprintf('\n=== Year-end cumulative terms (km3; + = into layer) ===\n');
disp(T(~contains(T.quantity, {'closure', 'FWbox'}), :));

fprintf('\n=== A4: peak net cumulative storage, 0-50 m ===\n');
for y = [2018 2019]
    fprintf('%d: Kb 1e-3 %.2f km3 (%s) | Kb 1e-4 %.2f km3 (%s)\n', y, ...
        val('vhigh', y, 'L0_50', 'net_peak'), vald('vhigh', y, 'L0_50', 'net_peak'), ...
        val('high',  y, 'L0_50', 'net_peak'), vald('high',  y, 'L0_50', 'net_peak'));
end
fprintf('\n=== A5: 50-200 m, 2019, transport through bottom (FW_base), Kb 1e-3: %.2f km3 (text: -0.57) ===\n', ...
    val('vhigh', 2019, 'L50_200', 'FW_base_yearend'));
fprintf('\n=== A6: 0-50 m, 2019, transport through bottom (FW_base): Kb 1e-3 %.2f | Kb 1e-4 %.2f km3 (text: "near zero") ===\n', ...
    val('vhigh', 2019, 'L0_50', 'FW_base_yearend'), val('high', 2019, 'L0_50', 'FW_base_yearend'));
bv = val('vhigh', 2018, 'L0_50', 'FW_base_yearend');  bh = val('high', 2018, 'L0_50', 'FW_base_yearend');
fprintf('\n=== A7: 0-50 m, 2018, transport through bottom: Kb 1e-3 %.2f | Kb 1e-4 %.2f km3 -> %+.1f%% (text: ~15%%) ===\n', ...
    bv, bh, 100 * (bv - bh) / bh);
fprintf('\n=== Budget closure (cumulative net minus change in layer FW volume), max |diff| = %.3g km3 ===\n', ...
    max(abs(T.value_km3(strcmp(T.quantity, 'closure_net_minus_FWbox')))));

%% Write CSV with provenance header
out = fullfile(here, 'check_budget_A4_A7.csv');
fid = fopen(out, 'w');
fprintf(fid, '# Annual cumulative FW budget terms (km3, + = into layer), compute_budget.m, Sref = %.1f\n', Sref);
fprintf(fid, '# source: %s, %s (in ameralik_nuup_kangerlua/); script: paper_checks_2026_10/check_budget_A4_A7.m; %s\n', ...
    runs{1,1}, runs{2,1}, datestr(now, 'yyyy-mm-dd HH:MM'));
fclose(fid);
writetable(T, out, 'WriteMode', 'append', 'WriteVariableNames', true);

%% Check figure: same lines as the paper figure, to compare by eye
fig = figure('Visible', 'off', 'Units', 'centimeters', 'Position', [2 2 18 18]);
cols = lines(5);
for L = 1:size(layers, 1)
    ax = subplot(2, 1, L); hold(ax, 'on');
    tag = sprintf('L%d_%d', layers(L,1), layers(L,2));
    for y = [2018 2019]
        for r = 1:2
            ky = sprintf('%s_%s_y%d', runs{r,2}, tag, y);
            lsty = {'-', '--'}; lsty = lsty{r};
            for t = 1:numel(terms)
                col = cols(t,:); if t == 5, col = [0 0 0]; end
                h = plot(ax, cum.(ky).date, cum.(ky).(terms{t}), 'Color', col, 'LineStyle', lsty, 'LineWidth', 1.2);
                if y == 2018, h.DisplayName = sprintf('%s %s', strrep(terms{t}, '_', '\_'), runs{r,2}); else, h.HandleVisibility = 'off'; end
            end
            [pk, ipk] = max(cum.(ky).FW_sum);
            plot(ax, cum.(ky).date(ipk), pk, 'ko', 'MarkerFaceColor', 'y', 'HandleVisibility', 'off');
        end
    end
    grid(ax, 'on'); ylabel(ax, 'Cumulative FW transport (km^3)');
    title(ax, sprintf('%d-%d m (solid Kb 1e-3, dashed Kb 1e-4; yellow = peak net)', layers(L,1), layers(L,2)));
    if L == 2, legend(ax, 'Location', 'eastoutside', 'FontSize', 6); end
end
exportgraphics(fig, fullfile(here, 'check_budget_A4_A7.png'), 'Resolution', 150);
fprintf('Wrote %s and check_budget_A4_A7.png\n', out);

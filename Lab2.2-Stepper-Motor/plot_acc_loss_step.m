%% exp2_all_in_one.m — Experiment 2 (WithAcc): Dual X-Axis Plots (100 Hz Grid), Summary & Appendix
clear; clc; close all;

%% ---------- 1. Settings ----------
base_dir            = 'experiment_data';
exp_name            = 'WithAcc';
freqs               = 100:100:2000;
num_trials          = 3;
steps_rev           = 200;    % Full steps per revolution (1.8 deg/step)

% Thresholds
step_loss_threshold = 200;    % Fig 1 threshold: 200 steps (1 full-step revolution)
ss_start            = 0.5;    % Steady-state window start (s)
ss_end              = 2.0;    % Steady-state window end (s)
loss_pct_thresh     = 0.15;   % Fig 2 threshold: >= 15% RPM drop from ideal
stall_vel_thresh    = 0.05;   % Fig 2 threshold: minimum angular velocity (rad/s)

modes = {
    'FullStep',   1,  'Full-Step';
    'HalfStep',   2,  'Half-Step';
    'Micro_1_4',  4,  'Micro 1/4';
    'Micro_1_8',  8,  'Micro 1/8';
    'Micro_1_16', 16, 'Micro 1/16';
    'Micro_1_32', 32, 'Micro 1/32'
};
colors  = lines(6);
markers = {'o', 's', '^', 'd', 'v', 'p'};

num_modes = size(modes, 1);
num_freqs = numel(freqs);
M_all     = cell2mat(modes(:, 2));

%% ---------- 2. Load WithAcc Data & Compute Both Metrics ----------
accel_median      = nan(num_modes, num_freqs);   % Exact acceleration: (f - 0) / dt (Hz/s)
loss_steps_median = nan(num_modes, num_freqs);   % Median lost step count (steps)
lost_trial_count  = nan(num_modes, num_freqs);   % Number of failed trials (0 to 3)

loss_app_str      = strings(num_freqs, num_modes); % Appendix: Lost steps (Mean ± SD)
trial_app_str     = strings(num_freqs, num_modes); % Appendix: Failed trials (Lost/3)

for m = 1:num_modes
    M             = M_all(m);
    steps_per_rad = (steps_rev * M) / (2 * pi);

    for fi = 1:num_freqs
        f          = freqs(fi);
        rpm_ideal  = (f * 60) / (steps_rev * M);

        tr_accel   = nan(1, num_trials);
        tr_loss    = nan(1, num_trials);
        tr_is_lost = nan(1, num_trials);

        for tr = 1:num_trials
            fpath = fullfile(base_dir, exp_name, modes{m, 1}, ...
                sprintf('%s_%s_%dHz_T%d.mat', exp_name, modes{m, 1}, f, tr));
            if ~exist(fpath, 'file'), continue; end

            S = load(fpath);
            t = S.out.vel_sig.Time(:);
            v = abs(S.out.vel_sig.Data(:));

            % Exact step acceleration: (f_target - 0) / dt (Hz/s)
            dt           = mean(diff(t));
            tr_accel(tr) = (f - 0) / dt;

            % Metric 1: Cumulative Lost Step Count over total run duration
            duration     = t(end) - t(1);
            cmd_steps    = f * duration;
            actual_steps = trapz(t, v) * steps_per_rad;
            tr_loss(tr)  = max(0, cmd_steps - actual_steps);

            % Metric 2: Trial Loss Check (steady-state 0.5 - 2.0 s)
            idx_ss = (t >= ss_start) & (t <= ss_end);
            if any(idx_ss)
                w_ss           = mean(v(idx_ss));
                rpm_actual     = w_ss * 60 / (2 * pi);
                rpm_drop_ratio = (rpm_ideal - rpm_actual) / rpm_ideal;
                tr_is_lost(tr) = double((w_ss < stall_vel_thresh) || (rpm_drop_ratio >= loss_pct_thresh));
            end
        end

        accel_median(m, fi)      = median(tr_accel, 'omitnan');
        loss_steps_median(m, fi) = median(tr_loss,  'omitnan');

        valid_trials = tr_is_lost(~isnan(tr_is_lost));
        if ~isempty(valid_trials)
            lost_trial_count(m, fi) = sum(valid_trials);
            trial_app_str(fi, m)    = sprintf('%d/%d', sum(valid_trials), numel(valid_trials));
        else
            trial_app_str(fi, m)    = "N/A";
        end

        valid_loss = tr_loss(~isnan(tr_loss));
        if ~isempty(valid_loss)
            loss_app_str(fi, m) = sprintf('%.1f %s %.1f', ...
                mean(valid_loss), char(177), std(valid_loss, 0));
        else
            loss_app_str(fi, m) = "N/A";
        end
    end
end

%% ---------- 3. Compute Critical Thresholds & Reference Time Step ----------
active_idx = find(any(~isnan(loss_steps_median), 2));
accel_axis = median(accel_median(active_idx, :), 1, 'omitnan');
valid_dt   = ~isnan(accel_axis) & (accel_axis > 0);
if any(valid_dt)
    dt_ref = median(freqs(valid_dt) ./ accel_axis(valid_dt));
else
    dt_ref = 0.001;
end

num_active       = numel(active_idx);
crit_accel_steps = nan(num_active, 1);
crit_freq_steps  = nan(num_active, 1);
crit_accel_trial = nan(num_active, 1);
crit_freq_trial  = nan(num_active, 1);
max_lost_steps   = nan(num_active, 1);

for i = 1:num_active
    m = active_idx(i);
    max_lost_steps(i) = max(loss_steps_median(m, :), [], 'omitnan');

    idx_200 = find(loss_steps_median(m, :) >= step_loss_threshold, 1, 'first');
    if ~isempty(idx_200)
        crit_accel_steps(i) = accel_median(m, idx_200);
        crit_freq_steps(i)  = freqs(idx_200);
    end

    idx_tr = find(lost_trial_count(m, :) >= 1, 1, 'first');
    if ~isempty(idx_tr)
        crit_accel_trial(i) = accel_median(m, idx_tr);
        crit_freq_trial(i)  = freqs(idx_tr);
    end
end

%% ---------- 4. FIG 1: Acceleration & Pull-in Freq vs Lost Step Count ----------
fig1 = figure('Color', 'w', 'Position', [50 80 940 550]);
ax1  = axes('Parent', fig1, 'Position', [0.09 0.24 0.87 0.68], 'FontSize', 8.5);
hold(ax1, 'on'); grid(ax1, 'on'); box(ax1, 'on');

for m = 1:num_modes
    if all(isnan(loss_steps_median(m, :))), continue; end
    plot(ax1, accel_median(m, :), loss_steps_median(m, :), ['-' markers{m}], ...
        'Color', colors(m, :), 'LineWidth', 1.8, 'MarkerSize', 5, ...
        'DisplayName', modes{m, 3});
end

yline(ax1, step_loss_threshold, '--r', 'LineWidth', 1.6, ...
    'DisplayName', sprintf('Loss Threshold (%d steps)', step_loss_threshold));

xlabel(ax1, 'Acceleration (Hz/s)  [(f_{target} - 0) / \Deltat]', 'FontWeight', 'bold', 'FontSize', 10);
ylabel(ax1, 'Lost Step Count (steps)', 'FontWeight', 'bold', 'FontSize', 10);
title(ax1, 'Exp2 (WithAcc): Acceleration vs Lost Step Count', 'FontWeight', 'bold', 'FontSize', 11);
legend(ax1, 'Location', 'northwest', 'FontSize', 9);

set_dual_100hz_axes(ax1, freqs, dt_ref);

%% ---------- 5. FIG 2: Acceleration & Pull-in Freq vs Lost Trial Count ----------
fig2 = figure('Color', 'w', 'Position', [100 60 940 550]);
ax2  = axes('Parent', fig2, 'Position', [0.09 0.24 0.87 0.68], 'FontSize', 8.5);
hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on');

for m = 1:num_modes
    if all(isnan(lost_trial_count(m, :))), continue; end
    plot(ax2, accel_median(m, :), lost_trial_count(m, :), ['-' markers{m}], ...
        'Color', colors(m, :), 'LineWidth', 1.8, 'MarkerSize', 5.5, ...
        'DisplayName', modes{m, 3});
end

% Vertical dashed lines showing Critical Pull-in Frequency / Acceleration per mode
for i = 1:num_active
    if ~isnan(crit_accel_trial(i))
        m = active_idx(i);
        xline(ax2, crit_accel_trial(i), '--', ...
            'Color', colors(m, :), 'LineWidth', 1.6, ...
            'DisplayName', sprintf('%s Pull-in Limit (%d Hz)', modes{m, 3}, crit_freq_trial(i)));
    end
end

xlabel(ax2, 'Acceleration (Hz/s)  [(f_{target} - 0) / \Deltat]', 'FontWeight', 'bold', 'FontSize', 10);
ylabel(ax2, 'Lost Trial Count (out of 3)', 'FontWeight', 'bold', 'FontSize', 10);
title(ax2, 'Exp2 (WithAcc): Acceleration vs Lost Trial Count (0.5–2.0 s)', 'FontWeight', 'bold', 'FontSize', 11);
ylim(ax2, [-0.2 3.4]);
yticks(ax2, 0:1:3);
legend(ax2, 'Location', 'northwest', 'FontSize', 9);

set_dual_100hz_axes(ax2, freqs, dt_ref);

%% ---------- 6. Chapter 4 Summary & Appendix Tables ----------
SummaryTable = table( ...
    string(modes(active_idx, 3)), M_all(active_idx), ...
    crit_accel_steps, crit_freq_steps, ...
    crit_accel_trial, crit_freq_trial, max_lost_steps, ...
    'VariableNames', {'Mode', 'Divisions', ...
    'CritAccel_200Steps_Hzps', 'CritPullInFreq_200Steps_Hz', ...
    'CritAccel_TrialLoss_Hzps', 'CritPullInFreq_TrialLoss_Hz', 'MaxLostSteps'});

accel_col   = accel_axis(:);
active_cols = string(modes(active_idx, 1));

Appendix_LostSteps_Table = array2table(loss_app_str(:, active_idx), 'VariableNames', active_cols);
Appendix_LostSteps_Table = addvars(Appendix_LostSteps_Table, freqs(:), accel_col, ...
    'Before', 1, 'NewVariableNames', {'PullInFreq_Hz', 'Accel_Hzps'});

Appendix_LostTrials_Table = array2table(trial_app_str(:, active_idx), 'VariableNames', active_cols);
Appendix_LostTrials_Table = addvars(Appendix_LostTrials_Table, freqs(:), accel_col, ...
    'Before', 1, 'NewVariableNames', {'PullInFreq_Hz', 'Accel_Hzps'});

disp('=== Exp2 Summary Table (Critical Accelerations & Pull-in Frequencies) ===');
disp(SummaryTable);

disp('=== Appendix Table: Lost Step Count (Mean ± SD) ===');
disp(Appendix_LostSteps_Table);

disp('=== Appendix Table: Lost Trial Count (Lost/3) ===');
disp(Appendix_LostTrials_Table);

%% ---------- 7. Save All Outputs ----------
out_dir = fullfile(pwd, 'figures_Exp2');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

exportgraphics(fig1, fullfile(out_dir, 'Fig1_Exp2_Accel_vs_LossSteps.png'),  'Resolution', 300);
exportgraphics(fig2, fullfile(out_dir, 'Fig2_Exp2_Accel_vs_TrialLoss.png'),  'Resolution', 300);
writetable(SummaryTable,              fullfile(out_dir, 'Exp2_Summary_Table.csv'));
writetable(Appendix_LostSteps_Table,  fullfile(out_dir, 'Appendix_Exp2_LostSteps_Mean_SD.csv'));
writetable(Appendix_LostTrials_Table, fullfile(out_dir, 'Appendix_Exp2_LostTrials.csv'));

fprintf('\nSaved all Exp2 figures and CSV tables to: %s\n', out_dir);

%% ---------- Helper: Align Both X-Axes to Every 100 Hz Step ----------
function set_dual_100hz_axes(ax_main, freqs, dt_ref)
    freq_ticks = 100:100:max(freqs);
    xlim_freq  = [50, max(freqs) + 50];

    ax_main.XLim  = xlim_freq / dt_ref;
    ax_main.XTick = freq_ticks / dt_ref;

    drawnow;
    pos = ax_main.Position;
    ax_sub = axes('Parent', ax_main.Parent, ...
        'Position', [pos(1), pos(2) - 0.125, pos(3), 1e-4], ...
        'Color', 'none', ...
        'YColor', 'none', ...
        'YTick', [], ...
        'Box', 'off', ...
        'XLim', xlim_freq, ...
        'XTick', freq_ticks, ...
        'FontSize', ax_main.FontSize);
    xlabel(ax_sub, 'Command / Pull-in Frequency, f_{target} (Hz)', 'FontWeight', 'bold', 'FontSize', 10);
    axes(ax_main);
end
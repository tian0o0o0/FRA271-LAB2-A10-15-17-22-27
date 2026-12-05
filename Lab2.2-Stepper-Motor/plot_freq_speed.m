%% exp1_all_in_one.m — Experiment 1 (NoAcc): All Plots, Chapter 4 Summary & Appendix Tables
clear; clc; close all;

%% ---------- 1. Settings ----------
base_dir   = 'experiment_data';
exp_name   = 'NoAcc';
freqs      = 100:100:2000;
num_trials = 3;
steps_rev  = 200;      % Full steps per revolution (1.8 deg/step)
ss_start   = 0.5;      % Steady-state window start (s)
ss_end     = 2.0;      % Steady-state window end (s)
round_dec  = 3;        % Decimal places for grouping duplicate step-angle values

modes = {
    'FullStep',   1,  'Full-Step';
    'HalfStep',   2,  'Half-Step';
    'Micro_1_4',  4,  'Micro 1/4';
    'Micro_1_8',  8,  'Micro 1/8';
    'Micro_1_16', 16, 'Micro 1/16';
    'Micro_1_32', 32, 'Micro 1/32'
};
colors = lines(6);

num_modes = size(modes, 1);
num_freqs = numel(freqs);
M_all     = cell2mat(modes(:, 2));

%% ---------- 2. Theoretical Values ----------
rpm_ideal         = (freqs * 60) ./ (steps_rev * M_all);   % [modes x freqs] (RPM)
step_angle_theory = 360 ./ (steps_rev * M_all);            % [modes x 1] (deg/step)

%% ---------- 3. Load All Exp1 Data & Compute Metrics ----------
rpm_median        = nan(num_modes, num_freqs);
step_angle_median = nan(num_modes, num_freqs);

rpm_app_str       = strings(num_freqs, num_modes);         % Transposed [20 x 6] Mean ± SD
step_app_str      = strings(num_freqs, num_modes);         % Transposed [20 x 6] Mean ± SD

for m = 1:num_modes
    mode_folder = modes{m, 1};

    for fi = 1:num_freqs
        f           = freqs(fi);
        tr_rpm      = nan(1, num_trials);
        tr_step_ang = nan(1, num_trials);

        for tr = 1:num_trials
            fpath = fullfile(base_dir, exp_name, mode_folder, ...
                sprintf('%s_%s_%dHz_T%d.mat', exp_name, mode_folder, f, tr));
            if ~exist(fpath, 'file'), continue; end

            S = load(fpath);
            t = S.out.vel_sig.Time(:);
            v = abs(S.out.vel_sig.Data(:));   % Angular velocity |omega| (rad/s)

            % Extract steady-state window (0.5 - 2.0 s)
            idx_ss = (t >= ss_start) & (t <= ss_end);
            t_ss   = t(idx_ss);
            v_ss   = v(idx_ss);

            if numel(t_ss) < 2, continue; end
            dt_ss = t_ss(end) - t_ss(1);
            if dt_ss <= 0, continue; end

            % Average rotational speed (RPM)
            w_ss       = mean(v_ss);
            tr_rpm(tr) = w_ss * 60 / (2 * pi);

            % Actual step angle (deg/step) = Angular distance (deg) / Command pulses
            ang_dist_deg    = trapz(t_ss, v_ss) * (180 / pi);
            cmd_pulses      = f * dt_ss;
            tr_step_ang(tr) = ang_dist_deg / cmd_pulses;
        end

        % Medians across 3 trials for plotting
        rpm_median(m, fi)        = median(tr_rpm,      'omitnan');
        step_angle_median(m, fi) = median(tr_step_ang, 'omitnan');

        % Mean ± SD strings across 3 trials for Appendix tables (20 x 6)
        valid_rpm = tr_rpm(~isnan(tr_rpm));
        if ~isempty(valid_rpm)
            rpm_app_str(fi, m) = sprintf('%.2f %s %.2f', ...
                mean(valid_rpm), char(177), std(valid_rpm, 0));
        else
            rpm_app_str(fi, m) = "N/A";
        end

        valid_ang = tr_step_ang(~isnan(tr_step_ang));
        if ~isempty(valid_ang)
            step_app_str(fi, m) = sprintf('%.4f %s %.4f', ...
                mean(valid_ang), char(177), std(valid_ang, 0));
        else
            step_app_str(fi, m) = "N/A";
        end
    end
end

%% ---------- 4. FIG 1: Pulse Frequency vs Motor Speed (RPM) ----------
fig1 = figure('Color', 'w', 'Position', [60 100 760 480]);
hold on; grid on; grid minor; box on;

for m = 1:num_modes
    plot(freqs, rpm_ideal(m, :), '--', 'Color', colors(m, :)*0.5 + 0.5, 'HandleVisibility', 'off');
    plot(freqs, rpm_median(m, :), '-o', 'Color', colors(m, :), ...
        'LineWidth', 1.8, 'MarkerSize', 4, 'DisplayName', modes{m, 3});
end
plot(nan, nan, '--', 'Color', [.6 .6 .6], 'DisplayName', 'Ideal: 60f/(200M)');

xlabel('Pulse Frequency f (Hz)', 'FontWeight', 'bold');
ylabel('Speed (RPM)', 'FontWeight', 'bold');
title('Exp1: Pulse Frequency vs Motor Speed (Steady-State 0.5–2.0 s)', 'FontWeight', 'bold');
xlim([50 2050]);
ylim([-10 300]);
legend('Location', 'northwest', 'FontSize', 9);

%% ---------- 5. FIG 2: Actual Step Angle vs Theoretical Step Angle ----------
fig2 = figure('Color', 'w', 'Position', [840 100 760 480]);
hold on; grid on; grid minor; box on;

for m = 1:num_modes
    yline(step_angle_theory(m), '--', 'Color', colors(m, :)*0.5 + 0.5, ...
        'LineWidth', 1.2, 'HandleVisibility', 'off');
    plot(freqs, step_angle_median(m, :), '-o', 'Color', colors(m, :), ...
        'LineWidth', 1.8, 'MarkerSize', 4, 'DisplayName', ...
        sprintf('%s (Theory: %.4g°)', modes{m, 3}, step_angle_theory(m)));
end
plot(nan, nan, '--', 'Color', [.6 .6 .6], 'DisplayName', 'Theoretical: 1.8°/M');

xlabel('Pulse Frequency f (Hz)', 'FontWeight', 'bold');
ylabel('Actual Step Angle (deg/step)', 'FontWeight', 'bold');
title('Exp1: Actual Step Angle vs Theoretical Step Angle (0.5–2.0 s)', 'FontWeight', 'bold');
xlim([50 2050]);
ylim([-0.1 2.1]);
legend('Location', 'northeast', 'FontSize', 8.5);

%% ---------- 6. Chapter 4 Summary Table (Table 1.2: Most-Duplicated Actual Step Angle) ----------
actual_deg_mode = nan(num_modes, 1);
dup_counts      = zeros(num_modes, 1);
error_pct       = nan(num_modes, 1);
valid_range     = strings(num_modes, 1);

for m = 1:num_modes
    valid_mask = step_angle_median(m, :) >= (0.5 * step_angle_theory(m));
    vals       = step_angle_median(m, valid_mask);

    if ~isempty(vals)
        vals_rounded        = round(vals, round_dec);
        [mode_bin, dup_cnt] = mode(vals_rounded);

        if dup_cnt > 1
            actual_deg_mode(m) = median(vals(vals_rounded == mode_bin));
        else
            actual_deg_mode(m) = median(vals);
        end

        dup_counts(m)  = dup_cnt;
        error_pct(m)   = ((actual_deg_mode(m) - step_angle_theory(m)) / step_angle_theory(m)) * 100;
        f_valid        = freqs(valid_mask);
        valid_range(m) = sprintf('%d-%d Hz', min(f_valid), max(f_valid));
    else
        valid_range(m) = "Stalled";
    end
end

SummaryTable = table(string(modes(:, 3)), M_all, step_angle_theory, actual_deg_mode, dup_counts, error_pct, valid_range, ...
    'VariableNames', {'Mode', 'Divisions', 'Theory_DegPerStep', 'Actual_Mode_DegPerStep', 'DuplicateCount', 'Error_Pct', 'TrackedFreqRange'});

%% ---------- 7. Appendix Tables (20x6 Transposed Mean ± SD) ----------
col_names = string(modes(:, 1));

Appendix_RPM_Table = array2table(rpm_app_str, 'VariableNames', col_names);
Appendix_RPM_Table = addvars(Appendix_RPM_Table, freqs(:), 'Before', 1, 'NewVariableNames', 'Freq_Hz');

Appendix_StepAngle_Table = array2table(step_app_str, 'VariableNames', col_names);
Appendix_StepAngle_Table = addvars(Appendix_StepAngle_Table, freqs(:), 'Before', 1, 'NewVariableNames', 'Freq_Hz');

%% ---------- 8. Display & Save All Outputs ----------
disp('=== Chapter 4 Summary Table (Table 1.2) ===');
disp(SummaryTable);

disp('=== Appendix Table: RPM (Mean ± SD) ===');
disp(Appendix_RPM_Table);

out_dir = fullfile(pwd, 'figures_Exp1');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

exportgraphics(fig1, fullfile(out_dir, 'Fig1_Exp1_Freq_vs_RPM.png'), 'Resolution', 300);
exportgraphics(fig2, fullfile(out_dir, 'Fig2_Exp1_StepAngle_Comparison.png'), 'Resolution', 300);
writetable(SummaryTable,             fullfile(out_dir, 'Exp1_StepAngle_Summary.csv'));
writetable(Appendix_RPM_Table,       fullfile(out_dir, 'Appendix_Exp1_RPM_Mean_SD.csv'));
writetable(Appendix_StepAngle_Table, fullfile(out_dir, 'Appendix_Exp1_StepAngle_Mean_SD.csv'));

fprintf('\nSaved all Exp1 figures and CSV tables to: %s\n', out_dir);
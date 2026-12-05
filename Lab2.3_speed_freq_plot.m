%% FRA271 (RMX) - Lab 2.3: Brushless DC Motor (BLDC) Data Analysis & Plotting
clear; clc; close all;

%% 1. ข้อมูลดิบจากการทดลอง (อ้างอิงจาก RMX_Lab2_BLDC_Log_V2 ล่าสุด)
Pp = 7; % จำนวนคู่ขั้วแม่เหล็กของมอเตอร์ A2212 13T 1000KV (14 Poles)

% --- ชุดที่ 1: ความสัมพันธ์ระหว่างความถี่ไฟฟ้า (fe) และความเร็วรอบ (Exp 3) ---
rpm_ref = [1800; 3600; 5400; 7200; 9000]; % ความเร็วสั่งงาน (RPM)

% ความเร็วที่อ่านได้จาก ST Motor Pilot (3 รอบต่อระดับความเร็ว)
rpm_pilot_trials = [
    1808,  1818, 1794;
    3540,  3648, 3636;
    5214,  5334, 5388;
    7206,  7110, 7044;
    10656, 9630, 8916
];

% คาบเวลา 1 ลูกคลื่นไฟฟ้า Te (ms) วัดจาก Oscilloscope (3 รอบต่อระดับความเร็ว)
Te_trials = [
    4.76, 4.76, 4.74;
    2.46, 2.36, 2.38;
    1.61, 1.60, 1.59;
    1.22, 1.23, 1.19;
    1.01, 1.02, 1.02
];

% --- ชุดที่ 2: มุมต่างเฟสและคาบเวลาย่อยที่ 3,000 RPM (Exp 1) ---
Te_3000    = [2.84, 2.87, 2.87]; % ms
dt12_3000  = [0.94, 0.97, 0.96]; % ms
dt23_3000  = [0.95, 0.96, 0.95]; % ms
dt13_3000  = [1.89, 1.92, 1.91]; % ms

theta12 = (dt12_3000 ./ Te_3000) * 360;
theta23 = (dt23_3000 ./ Te_3000) * 360;
theta13 = (dt13_3000 ./ Te_3000) * 360;

% ช่วงเวลาย่อย 1 คาบ (ms): [High, Floating Down, Low, Floating Up]
seg_trials = [
    0.96, 0.44, 0.96, 0.50;
    0.96, 0.45, 0.94, 0.50;
    0.95, 0.46, 0.95, 0.52
];

%% 2. การคำนวณทางวิศวกรรมและสถิติ (Mean, SD, %Error, Linear Fit)
fe_trials       = 1000 ./ Te_trials;          % ความถี่ไฟฟ้า (Hz)
rpm_calc_trials = (60 .* fe_trials) ./ Pp;    % ความเร็วรอบคำนวณ (RPM)

mean_pilot = mean(rpm_pilot_trials, 2);
sd_pilot   = std(rpm_pilot_trials, 0, 2);

mean_Te    = mean(Te_trials, 2);
sd_Te      = std(Te_trials, 0, 2);

mean_fe    = mean(fe_trials, 2);
sd_fe      = std(fe_trials, 0, 2);

mean_rpm   = mean(rpm_calc_trials, 2);
sd_rpm     = std(rpm_calc_trials, 0, 2);

err_vs_pilot = abs(mean_rpm - mean_pilot) ./ mean_pilot * 100;
err_vs_ref   = abs(mean_rpm - rpm_ref) ./ rpm_ref * 100;

% Linear Regression (RPM_calc = m * fe + c)
p = polyfit(mean_fe, mean_rpm, 1);
slope_exp     = p(1);
intercept_exp = p(2);
rpm_fit       = polyval(p, mean_fe);
R_sq          = 1 - sum((mean_rpm - rpm_fit).^2) / sum((mean_rpm - mean(mean_rpm)).^2);
slope_ideal   = 60 / Pp; % 8.5714 RPM/Hz

%% 3. รูปที่ 1: ความสัมพันธ์ระหว่างความถี่ไฟฟ้า (fe) กับความเร็วรอบมอเตอร์
fig1 = figure('Color', 'w', 'Position', [100, 100, 840, 520]);
try fig1.Theme = 'light'; catch; end % ป้องกัน MATLAB Dark Mode เปลี่ยนสีตัวอักษรเป็นสีเทา
hold on;

fe_grid = linspace(180, 1060, 200);
plot(fe_grid, slope_ideal * fe_grid, '--', 'Color', [0.25 0.25 0.25], 'LineWidth', 1.6, ...
    'DisplayName', sprintf('Theoretical Ideal (RPM = 60/7 \\cdot f_e, Slope = %.2f)', slope_ideal));
plot(fe_grid, polyval(p, fe_grid), '-', 'Color', [0.00 0.45 0.74], 'LineWidth', 2.0, ...
    'DisplayName', sprintf('Linear Regression Fit (Slope = %.2f, R^2 = %.5f)', slope_exp, R_sq));
errorbar(mean_fe, mean_rpm, sd_rpm, sd_rpm, sd_fe, sd_fe, 'o', ...
    'Color', [0.85 0.10 0.10], 'MarkerFaceColor', [0.85 0.10 0.10], ...
    'MarkerSize', 6, 'LineWidth', 1.5, 'CapSize', 5, ...
    'DisplayName', 'Experimental Mean \pm SD (n = 3)');

% ใส่ป้ายกำกับตัวเลขสีดำทุกจุด
dx = [-55, -65, -70, -75, -85];
dy = [450, 480, 500, 520, 450];
for i = 1:length(rpm_ref)
    text(mean_fe(i) + dx(i), mean_rpm(i) + dy(i), ...
        sprintf('%.0f RPM\n(%.1f Hz)', mean_rpm(i), mean_fe(i)), ...
        'FontSize', 9.5, 'FontWeight', 'bold', 'Color', 'k');
end

% ตั้งค่า Title, Label, Legend เป็นสีดำสนิท ('k')
title('Relationship Between Electrical Frequency (f_e) and BLDC Motor Speed', ...
    'FontSize', 13, 'FontWeight', 'bold', 'Color', 'k');
xlabel('Electrical Commutation Frequency, f_e (Hz)', ...
    'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');
ylabel('Calculated Mechanical Speed (RPM)', ...
    'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');

lgd1 = legend('Location', 'northwest', 'FontSize', 9.5);
set(lgd1, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', 'k');

% เปิด Grid หลัก + Grid ย่อย และตั้งค่า set(gca, ...)
grid on;
grid minor;
xlim([150, 1080]);
ylim([1000, 9800]);
set(gca, ...
    'Color', 'w', ...
    'XColor', 'k', ...
    'YColor', 'k', ...
    'GridColor', [0.25 0.25 0.25], ...
    'GridAlpha', 0.35, ...
    'MinorGridColor', [0.55 0.55 0.55], ...
    'MinorGridAlpha', 0.25, ...
    'LineWidth', 1.0, ...
    'Box', 'on', ...
    'Layer', 'top', ...
    'FontSize', 10.5);

exportgraphics(fig1, 'Fig1_Fe_vs_RPM.png', 'BackgroundColor', 'white', 'Resolution', 300);

%% 4. รูปที่ 2: กราฟแท่งเปรียบเทียบความเร็วสั่งงาน, Motor Pilot และ Oscilloscope
fig2 = figure('Color', 'w', 'Position', [150, 150, 860, 520]);
try fig2.Theme = 'light'; catch; end
hold on;

b = bar(1:5, [rpm_ref, mean_pilot, mean_rpm], 'grouped');
b(1).FaceColor = [0.62 0.79 0.88]; b(1).EdgeColor = 'k';
b(2).FaceColor = [0.26 0.57 0.78]; b(2).EdgeColor = 'k';
b(3).FaceColor = [0.94 0.40 0.28]; b(3).EdgeColor = 'k';

x_pilot = b(2).XEndPoints;
x_calc  = b(3).XEndPoints;
errorbar(x_pilot, mean_pilot, sd_pilot, 'k', 'LineStyle', 'none', 'LineWidth', 1.3, 'CapSize', 4);
errorbar(x_calc,  mean_rpm,   sd_rpm,   'k', 'LineStyle', 'none', 'LineWidth', 1.3, 'CapSize', 4);

for i = 1:5
    text(x_calc(i), mean_rpm(i) + sd_rpm(i) + 180, sprintf('%.0f', mean_rpm(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold', 'Color', 'k');
end

text(3.25, 9600, {'Voltage Saturation (12V Bus Limit)', 'Calc = 8,431 RPM (-6.32% vs Ref)'}, ...
    'FontSize', 9.5, 'FontWeight', 'bold', 'Color', 'k', ...
    'BackgroundColor', [1 0.96 0.94], 'EdgeColor', 'k', 'Margin', 4);

title('Comparison of Commanded, Motor Pilot, and Oscilloscope Calculated Speeds', ...
    'FontSize', 12.5, 'FontWeight', 'bold', 'Color', 'k');
xlabel('Target Speed Level (RPM)', 'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');
ylabel('Mechanical Speed (RPM)', 'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');

lgd2 = legend({'Commanded Speed (Ref)', 'ST Motor Pilot Speed', 'Oscilloscope Calculated Speed (Mean \pm SD)'}, ...
    'Location', 'northwest', 'FontSize', 9.5);
set(lgd2, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', 'k');

grid on;
grid minor;
xticks(1:5);
xticklabels({'1,800 RPM', '3,600 RPM', '5,400 RPM', '7,200 RPM', '9,000 RPM'});
ylim([0, 11200]);
set(gca, ...
    'Color', 'w', ...
    'XColor', 'k', ...
    'YColor', 'k', ...
    'GridColor', [0.25 0.25 0.25], ...
    'GridAlpha', 0.35, ...
    'MinorGridColor', [0.55 0.55 0.55], ...
    'MinorGridAlpha', 0.25, ...
    'XGrid', 'off', ...
    'XMinorGrid', 'off', ...
    'LineWidth', 1.0, ...
    'Box', 'on', ...
    'Layer', 'top', ...
    'FontSize', 10.5);

exportgraphics(fig2, 'Fig2_Speed_Comparison.png', 'BackgroundColor', 'white', 'Resolution', 300);

%% 5. รูปที่ 3: สรุปผลมุมเฟส (Phase Shift) และช่วงเวลา 1 คาบที่ 3,000 RPM
fig3 = figure('Color', 'w', 'Position', [200, 200, 940, 440]);
try fig3.Theme = 'light'; catch; end

% Subplot 1: Phase Shift Angles
subplot(1, 2, 1); hold on;
mean_th  = [mean(theta12), mean(theta23), mean(theta13)];
sd_th    = [std(theta12),  std(theta23),  std(theta13)];
ideal_th = [120, 120, 240];

b_th = bar(1:3, [ideal_th; mean_th]', 'grouped');
b_th(1).FaceColor = [0.75 0.75 0.75]; b_th(1).EdgeColor = 'k';
b_th(2).FaceColor = [0.18 0.55 0.34]; b_th(2).EdgeColor = 'k';
errorbar(b_th(2).XEndPoints, mean_th, sd_th, 'k', 'LineStyle', 'none', 'LineWidth', 1.3, 'CapSize', 4);

for i = 1:3
    text(b_th(2).XEndPoints(i), mean_th(i) + sd_th(i) + 6, sprintf('%.1f^\\circ', mean_th(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold', 'Color', 'k');
end
title('(a) 3-Phase Shift Angles at 3,000 RPM', 'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');
ylabel('Phase Angle (Degrees)', 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', 'k');
lgd3a = legend({'Theoretical Ideal', 'Measured (Mean \pm SD)'}, 'Location', 'northwest', 'FontSize', 8.5);
set(lgd3a, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', 'k');

grid on; grid minor;
xticks(1:3); xticklabels({'\Delta\theta_{12} (U-V)', '\Delta\theta_{23} (V-W)', '\Delta\theta_{13} (U-W)'});
ylim([0, 280]);
set(gca, 'Color', 'w', 'XColor', 'k', 'YColor', 'k', ...
    'GridColor', [0.25 0.25 0.25], 'GridAlpha', 0.35, ...
    'MinorGridColor', [0.55 0.55 0.55], 'MinorGridAlpha', 0.25, ...
    'XGrid', 'off', 'XMinorGrid', 'off', 'LineWidth', 1.0, 'Box', 'on', 'Layer', 'top');

% Subplot 2: 1-Cycle Waveform Segments
subplot(1, 2, 2); hold on;
mean_seg  = mean(seg_trials, 1);
sd_seg    = std(seg_trials, 0, 1);
ideal_seg = [0.952, 0.476, 0.952, 0.476];

b_seg = bar(1:4, [ideal_seg; mean_seg]', 'grouped');
b_seg(1).FaceColor = [0.75 0.75 0.75]; b_seg(1).EdgeColor = 'k';
b_seg(2).FaceColor = [0.22 0.42 0.69]; b_seg(2).EdgeColor = 'k';
errorbar(b_seg(2).XEndPoints, mean_seg, sd_seg, 'k', 'LineStyle', 'none', 'LineWidth', 1.3, 'CapSize', 4);

for i = 1:4
    text(b_seg(2).XEndPoints(i), mean_seg(i) + sd_seg(i) + 0.03, sprintf('%.2f', mean_seg(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', 'k');
end
title('(b) 1-Cycle Trapezoidal Timing (Ch1)', 'FontSize', 11.5, 'FontWeight', 'bold', 'Color', 'k');
ylabel('Duration (ms)', 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', 'k');
lgd3b = legend({'Theoretical Ideal', 'Measured (Mean \pm SD)'}, 'Location', 'northeast', 'FontSize', 8.5);
set(lgd3b, 'Color', 'w', 'TextColor', 'k', 'EdgeColor', 'k');

grid on; grid minor;
xticks(1:4); xticklabels({'High (120^\circ)', 'Float Down (60^\circ)', 'Low (120^\circ)', 'Float Up (60^\circ)'});
ylim([0, 1.2]);
set(gca, 'Color', 'w', 'XColor', 'k', 'YColor', 'k', ...
    'GridColor', [0.25 0.25 0.25], 'GridAlpha', 0.35, ...
    'MinorGridColor', [0.55 0.55 0.55], 'MinorGridAlpha', 0.25, ...
    'XGrid', 'off', 'XMinorGrid', 'off', 'LineWidth', 1.0, 'Box', 'on', 'Layer', 'top');

exportgraphics(fig3, 'Fig3_Exp1_PhaseShift_Summary.png', 'BackgroundColor', 'white', 'Resolution', 300);
disp('บันทึกไฟล์รูปภาพพื้นหลังขาว ตัวอักษรสีดำครบทั้ง 3 ไฟล์เรียบร้อย!');
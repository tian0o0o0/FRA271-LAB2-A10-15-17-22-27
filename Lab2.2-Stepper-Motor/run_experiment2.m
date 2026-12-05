%% 1. ตั้งค่าพารามิเตอร์หลัก
model_name      = 'MotorXploer';     % ชื่อไฟล์โมเดล Simulink
sim_time        = '2.0';             % บันทึกข้อมูลจุดละ 2.0 วินาทีคงที่
freqs           = 100:100:2000;      % ความถี่เป้าหมาย 100 ถึง 2,000 Hz เพิ่มทีละ 100
num_trials      = 3;                 % ทำซ้ำ 3 ครั้งต่อจุดทดสอบ
en_run          = 0;                 % Active-Low: 0 = เปิดใช้งานมอเตอร์ (Run)
en_stop         = 1;                 % Active-Low: 1 = ปิดใช้งานมอเตอร์ (Disable/Stop)
stall_threshold = 0.05;              % ค่าความเร็วขั้นต่ำที่ถือว่าหมุน

%% 2. เลือก Drive Mode และตั้งค่าการรันต่อ (Mode Selection & Resume Control)
auto_skip_existing = true;          % true = ข้ามไฟล์ที่เคยบันทึกไปแล้วอัตโนมัติ
selected_modes     = {'FullStep', 'HalfStep'};   % เลือก 1 โหมด: {'FullStep'} | หลายโหมด: {'FullStep','HalfStep'} | ทั้งหมด: 'ALL'
start_freq         = 100;            % เริ่มที่ความถี่ไหน (เช่น 100 หรือ 800)

% ตารางโหมด DRV8825: {ชื่อโหมด, M0, M1, M2}
modes = {
    'FullStep',   0, 0, 0;
    'HalfStep',   1, 0, 0;
    'Micro_1_4',  0, 1, 0;
    'Micro_1_8',  1, 1, 0;
    'Micro_1_16', 0, 0, 1;
    'Micro_1_32', 1, 1, 1
};

% แปลงรายชื่อโหมดที่เลือกเป็นลำดับแถวในตาราง
if (ischar(selected_modes) || isstring(selected_modes)) && strcmpi(selected_modes, 'ALL')
    mode_indices = 1:size(modes, 1);
else
    if ischar(selected_modes) || isstring(selected_modes)
        selected_modes = {char(selected_modes)};
    end
    mode_indices = zeros(1, length(selected_modes));
    for k = 1:length(selected_modes)
        idx = find(strcmp(modes(:, 1), selected_modes{k}), 1);
        if isempty(idx)
            error('ชื่อโหมดไม่ถูกต้อง: %s (เลือกจาก FullStep, HalfStep, Micro_1_4, Micro_1_8, Micro_1_16, Micro_1_32 หรือ ''ALL'')', selected_modes{k});
        end
        mode_indices(k) = idx;
    end
end

acc_label     = 'WithAcc';   % บันทึกลงโฟลเดอร์และชื่อไฟล์ WithAcc
ss_check_time = 0.2;         % เริ่มเช็กช่วงความเร็วคงที่

base_dir = 'experiment_data';
if ~exist(base_dir, 'dir')
    mkdir(base_dir);
end

load_system(model_name);
total_runs = length(mode_indices) * length(freqs) * num_trials;
run_count  = 0;

%% 3. วนลูปเก็บข้อมูลเฉพาะโหมดที่เลือก (สั่งหยุดมอเตอร์ทุกครั้งหลังจบรอบ)
for m = mode_indices
    mode_name = modes{m, 1};
    m0_val    = modes{m, 2};
    m1_val    = modes{m, 3};
    m2_val    = modes{m, 4};

    save_dir = fullfile(base_dir, acc_label, mode_name);
    if ~exist(save_dir, 'dir')
        mkdir(save_dir);
    end

    for f = freqs
        % ตรวจสอบว่าถึงความถี่เริ่มต้นที่กำหนดไว้หรือยัง
        if f < start_freq
            run_count = run_count + num_trials;
            continue;
        end

        stalled_trials = 0;

        for trial = 1:num_trials
            run_count = run_count + 1;
            fname     = sprintf('%s_%s_%dHz_T%d.mat', acc_label, mode_name, f, trial);
            full_path = fullfile(save_dir, fname);

            % ถ้าเปิด auto_skip_existing และมีไฟล์นี้อยู่แล้ว -> ข้ามไปจุดถัดไปทันที
            if auto_skip_existing && exist(full_path, 'file')
                fprintf('[%d/%d] SKIP (มีไฟล์แล้ว): %s\n', run_count, total_runs, fname);

                prev = load(full_path, 'out');
                t_data = prev.out.vel_sig.Time;
                v_data = abs(prev.out.vel_sig.Data);
                if mean(v_data(t_data >= ss_check_time)) < stall_threshold
                    stalled_trials = stalled_trials + 1;
                end
                continue;
            end

            % --- เริ่มรันจริง ---
            fprintf('[%d/%d] %s | %s | %d Hz | Trial %d (2.0s) ...\n', ...
                    run_count, total_runs, acc_label, mode_name, f, trial);

            en_val      = en_run;
            target_freq = f;
            out = sim(model_name, 'StopTime', sim_time);

            % สั่งหยุดมอเตอร์ทันทีหลังจบแต่ละรอบ
            target_freq = 0;
            en_val      = en_stop;
            sim(model_name, 'StopTime', '0.15');

            % บันทึกไฟล์ .mat
            save(full_path, 'out', 'acc_label', 'mode_name', 'f', 'trial');

            % ตรวจสอบความเร็วเฉลี่ยช่วงคงที่
            t_data = out.vel_sig.Time;
            v_data = abs(out.vel_sig.Data);
            steady_vel = mean(v_data(t_data >= ss_check_time));

            if isnan(steady_vel) || steady_vel < stall_threshold
                stalled_trials = stalled_trials + 1;
            end

            pause(0.6);
        end
    end
end

%% 4. ปิดการทำงานมอเตอร์เมื่อจบการทดลองทั้งหมด
target_freq = 0;
en_val      = en_stop;
sim(model_name, 'StopTime', '0.15');

fprintf('\nเสร็จสิ้นการเก็บข้อมูลทั้งหมดเรียบร้อยแล้ว!\n');
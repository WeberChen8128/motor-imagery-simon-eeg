function set_path = generate_synthetic_eeg(out_dir, seed)
%GENERATE_SYNTHETIC_EEG Create a privacy-free synthetic continuous MI-EEG .set file.
%   SET_PATH = GENERATE_SYNTHETIC_EEG(OUT_DIR, SEED) synthesizes a 12-channel,
%   250 Hz continuous EEGLAB dataset modeling contralateral mu (10.5 Hz) and
%   beta (20 Hz) event-related desynchronization (ERD) over C3/C4 during
%   Block 1 training (111/112) and Block 4 retention (141/142), separated by an
%   EEGLAB 'boundary' discontinuity event.
%
%   No real participant recordings or proprietary experiment parameters are used.

repo_root = fileparts(fileparts(mfilename('fullpath')));
if nargin < 1 || isempty(out_dir)
    out_dir = fullfile(repo_root, 'local');
end
if nargin < 2 || isempty(seed)
    seed = 42;
end

if exist('eeg_emptyset', 'file') ~= 2 || exist('pop_saveset', 'file') ~= 2
    error('mi:MissingEEGLAB', ...
        'EEGLAB functions (eeg_emptyset, pop_saveset) not found. Run `eeglab nogui` first.');
end

if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

rng(seed, 'twister');

% Recording geometry: 12 standard 10-20 channels at 250 Hz
srate = 250;
chan_labels = {'F3', 'Fz', 'F4', 'C3', 'Cz', 'C4', 'P3', 'Pz', 'P4', 'O1', 'Oz', 'O2'};
num_chan = numel(chan_labels);

n_trials_b1 = 40; % 20 left (111), 20 right (112)
n_trials_b4 = 40; % 20 left (141), 20 right (142)
isi_sec     = 5.5;
buffer_sec  = 5.0;

b1_classes = balanced_pair_schedule(n_trials_b1); % 1 = Left, 2 = Right
b4_classes = balanced_pair_schedule(n_trials_b4);

b1_dur_samples = round((buffer_sec + n_trials_b1 * isi_sec + buffer_sec) * srate);
b4_dur_samples = round((buffer_sec + n_trials_b4 * isi_sec + buffer_sec) * srate);
total_samples  = b1_dur_samples + b4_dur_samples;

t = (0:total_samples-1) / srate;

% Spatial lead weights for left (C3-centered) and right (C4-centered) SMR sources
w_left_smr  = [0.35; 0.10; 0.02; 1.00; 0.20; 0.05; 0.35; 0.10; 0.02; 0.05; 0.05; 0.02];
w_right_smr = [0.02; 0.10; 0.35; 0.05; 0.20; 1.00; 0.02; 0.10; 0.35; 0.02; 0.05; 0.05];

% Continuous mu (10.5 Hz) and beta (20 Hz) carrier oscillations with slow phase drift
phi_left_mu    = cumsum(0.02 * randn(1, total_samples));
phi_right_mu   = cumsum(0.02 * randn(1, total_samples));
phi_left_beta  = cumsum(0.03 * randn(1, total_samples));
phi_right_beta = cumsum(0.03 * randn(1, total_samples));

src_left_base  = 6.0 * sin(2 * pi * 10.5 * t + phi_left_mu) + ...
                 3.2 * sin(2 * pi * 20.0 * t + phi_left_beta);
src_right_base = 6.0 * sin(2 * pi * 10.5 * t + phi_right_mu) + ...
                 3.2 * sin(2 * pi * 20.0 * t + phi_right_beta);

env_left  = ones(1, total_samples);
env_right = ones(1, total_samples);

% Build events and apply contralateral ERD envelopes ([0.3, 3.2] s post-cue)
events = struct('type', {}, 'latency', {}, 'duration', {});

% Block 1 trials (111 = Left MI -> right-hemisphere C4 ERD; 112 = Right MI -> C3 ERD)
for k = 1:n_trials_b1
    lat = round((buffer_sec + (k - 1) * isi_sec) * srate) + 1;
    cls = b1_classes(k);
    events(end+1) = struct('type', 110 + cls, 'latency', lat, 'duration', 1); %#ok<AGROW>
    [env_left, env_right] = apply_erd_modulation(env_left, env_right, lat, cls, srate, 0.55);
end

% Inter-block discontinuity marker between B1 and B4
boundary_lat = b1_dur_samples + 1;
events(end+1) = struct('type', 'boundary', 'latency', boundary_lat, 'duration', 0);

% Block 4 trials with mild cross-block non-stationarity (slightly weaker ERD depth)
for k = 1:n_trials_b4
    lat = b1_dur_samples + round((buffer_sec + (k - 1) * isi_sec) * srate) + 1;
    cls = b4_classes(k);
    events(end+1) = struct('type', 140 + cls, 'latency', lat, 'duration', 1); %#ok<AGROW>
    [env_left, env_right] = apply_erd_modulation(env_left, env_right, lat, cls, srate, 0.45);
end

% Mild spatial drift in Block 4 to emulate realistic cross-block shift
data = w_left_smr * (src_left_base .* env_left) + ...
       w_right_smr * (src_right_base .* env_right);
b4_range = (b1_dur_samples + 1):total_samples;
drift_mix = eye(num_chan) + 0.05 * randn(num_chan, num_chan);
data(:, b4_range) = 0.92 * (drift_mix * data(:, b4_range));

% Add temporally correlated 1/f-like background activity and sensor noise
bg_sources = zeros(4, total_samples);
white_drv  = randn(4, total_samples);
for s = 2:total_samples
    bg_sources(:, s) = 0.85 * bg_sources(:, s - 1) + white_drv(:, s);
end
bg_mix = randn(num_chan, 4) * 1.8;
data = data + bg_mix * bg_sources + 2.2 * randn(num_chan, total_samples);

% Populate EEGLAB dataset structure
EEG = eeg_emptyset();
EEG.setname  = 'Synthetic_MI_Simon_Continuous';
EEG.srate    = srate;
EEG.nbchan   = num_chan;
EEG.pnts     = total_samples;
EEG.trials   = 1;
EEG.xmin     = 0;
EEG.xmax     = (total_samples - 1) / srate;
EEG.data     = single(data);
EEG.chanlocs = struct('labels', chan_labels);
EEG.event    = events;

if exist('eeg_checkset', 'file') == 2
    EEG = eeg_checkset(EEG, 'eventconsistency');
end

set_name = 'synthetic_mi_simon.set';
pop_saveset(EEG, 'filename', set_name, 'filepath', out_dir);
set_path = fullfile(out_dir, set_name);
fprintf('Saved synthetic continuous EEG dataset to: %s\n', set_path);
end

function classes = balanced_pair_schedule(n_trials)
classes = zeros(n_trials, 1);
for k = 1:2:n_trials
    if rand() < 0.5
        classes(k:k+1) = [1; 2];
    else
        classes(k:k+1) = [2; 1];
    end
end
end

function [env_left, env_right] = apply_erd_modulation(env_left, env_right, lat, cls, srate, depth)
idx_s = lat + round(0.3 * srate);
idx_e = lat + round(3.2 * srate);
win_len = idx_e - idx_s + 1;
taper = 0.5 * (1 - cos(2 * pi * (0:win_len-1) / (win_len - 1)));

if cls == 1
    % Left-hand imagery: contralateral ERD over right sensorimotor cortex (C4)
    env_right(idx_s:idx_e) = env_right(idx_s:idx_e) .* (1 - depth * taper);
    env_left(idx_s:idx_e)  = env_left(idx_s:idx_e)  .* (1 + 0.10 * taper);
else
    % Right-hand imagery: contralateral ERD over left sensorimotor cortex (C3)
    env_left(idx_s:idx_e)  = env_left(idx_s:idx_e)  .* (1 - depth * taper);
    env_right(idx_s:idx_e) = env_right(idx_s:idx_e) .* (1 + 0.10 * taper);
end
end

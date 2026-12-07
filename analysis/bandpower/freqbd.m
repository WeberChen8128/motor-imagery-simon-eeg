function results = freqbd(data_file, event_mapping_confirmed)
%FREQBD Within-block canonical log-PSD band feature baseline with linear SVM.
%   RESULTS = FREQBD(DATA_FILE, EVENT_MAPPING_CONFIRMED) extracts per-channel
%   mean log-power spectral density (dB via EEGLAB spectopo) across canonical
%   theta (4-7 Hz), alpha/mu (8-12 Hz), beta (13-29 Hz), and low-gamma
%   (30-45 Hz) bands on Block 1 trials (111 = left, 112 = right), then trains
%   a linear SVM on the first 80% of trials and evaluates on the final 20%.
%
%   Can also be executed directly from the MATLAB Editor after configuring the
%   defaults below.

if nargin < 1 || isempty(data_file)
    data_file = ''; % Full path to a local continuous EEGLAB .set recording
end
if nargin < 2 || isempty(event_mapping_confirmed)
    event_mapping_confirmed = false; % Set true after verifying docs/event_mapping.md
end

utils_dir = fullfile(fileparts(mfilename('fullpath')), '..', 'utils');
addpath(utils_dir);

% Hyperparameters
freq_range = [1, 45];    % Broadband preprocessing passband (Hz)
time_win   = [0.5, 3.5]; % Post-cue spectral estimation window (s)
train_frac = 0.8;        % Chronological training split fraction

% 1. Load and validate continuous recording
[EEG, event_codes, rec_name] = mi_load_set(data_file, event_mapping_confirmed, freq_range(2));
fprintf('\n========== Within-Block Spectral Baseline (B1): %s ==========\n', rec_name);

% 2. Band-pass filter (1-45 Hz) and common average reference
EEG = pop_eegfiltnew(EEG, 'locutoff', freq_range(1), 'hicutoff', freq_range(2), 'plotfreqz', 0);
EEG = pop_reref(EEG, [], 'keepref', 'off');

% 3. Extract Block 1 trials
[trials, labels] = mi_extract_trials(EEG, event_codes, [111, 112], time_win);
num_trials = numel(labels);
split_idx  = floor(num_trials * train_frac);

if split_idx < 4 || split_idx >= num_trials
    error('mi:InsufficientTrials', ...
        'Block 1 requires enough valid trials for an 80/20 chronological split (found %d).', num_trials);
end

% 4. Compute per-channel mean log-PSD (10*log10(uV^2/Hz)) in four bands
num_chan = size(EEG.data, 1);
X_all = zeros(num_trials, 4 * num_chan);

for i = 1:num_trials
    chunkdat = trials{i};
    chunkdat = chunkdat - mean(chunkdat, 2);

    % spectopo returns log-power spectral density in dB (10*log10(uV^2/Hz))
    [spectra, freqs] = spectopo(chunkdat, 0, EEG.srate, 'verbose', 'off', 'plot', 'off');

    theta_idx = find(freqs >= 4  & freqs <= 7);
    alpha_idx = find(freqs >= 8  & freqs <= 12);
    beta_idx  = find(freqs >= 13 & freqs <= 29);
    gamma_idx = find(freqs >= 30 & freqs <= 45);

    if isempty(theta_idx) || isempty(alpha_idx) || isempty(beta_idx) || isempty(gamma_idx)
        error('mi:EmptyFreqBand', ...
            'Spectral frequency grid lacks bins in one or more target bands (4-45 Hz).');
    end

    theta_db = mean(spectra(:, theta_idx), 2)';
    alpha_db = mean(spectra(:, alpha_idx), 2)';
    beta_db  = mean(spectra(:, beta_idx),  2)';
    gamma_db = mean(spectra(:, gamma_idx), 2)';

    X_all(i, :) = [theta_db, alpha_db, beta_db, gamma_db];
end

% 5. Chronological holdout split (first 80% train / last 20% test) and Z-score
X_train_raw = X_all(1:split_idx, :);
y_train     = labels(1:split_idx);
X_test_raw  = X_all(split_idx+1:end, :);
y_test      = labels(split_idx+1:end);
mi_check_split_labels(y_train, y_test);

[X_train, X_test] = mi_standardize(X_train_raw, X_test_raw);

% 6. Fit linear SVM and evaluate
svm_model  = fitcsvm(X_train, y_train, 'KernelFunction', 'linear', 'Standardize', false);
pred_train = predict(svm_model, X_train);
pred_test  = predict(svm_model, X_test);

train_acc = mean(pred_train == y_train) * 100;
test_acc  = mean(pred_test  == y_test)  * 100;
conf_mat  = confusionmat(y_test, pred_test, 'Order', [1; 2]);

fprintf('    Train trials (first 80%%): %d (accuracy: %.2f%%)\n', numel(y_train), train_acc);
fprintf('    Test trials  (last 20%%) : %d (accuracy: %.2f%%)\n', numel(y_test),  test_acc);
fprintf('    B1 holdout confusion matrix (rows = true [Left; Right], cols = predicted):\n');
disp(conf_mat);

results = struct( ...
    'recording', rec_name, ...
    'n_train', numel(y_train), ...
    'n_test', numel(y_test), ...
    'train_acc', train_acc, ...
    'test_acc', test_acc, ...
    'confusion_matrix', conf_mat);
end

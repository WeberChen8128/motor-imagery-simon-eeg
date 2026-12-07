function results = cspmi(data_file, event_mapping_confirmed)
%CSPMI Within-block CSP-LDA baseline on Block 1 with chronological holdout.
%   RESULTS = CSPMI(DATA_FILE, EVENT_MAPPING_CONFIRMED) evaluates motor imagery
%   direction decoding within Block 1 (111 = left, 112 = right) using the first
%   80% of trials in chronological order for training and the final 20% for
%   testing.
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

% Hyperparameters (more compact feature space for the smaller within-block split)
freq_range = [8, 30];   % Sensorimotor mu/beta passband (Hz)
time_win   = [0.2, 3.0]; % Post-cue imagery analysis window (s)
m_pairs    = 2;         % CSP spatial filter pairs (2*m_pairs = 4 features)
gamma_csp  = 0.1;       % Covariance shrinkage intensity
gamma_lda  = 0.2;       % Regularized LDA shrinkage intensity
train_frac = 0.8;       % Chronological training split fraction

% 1. Load and validate continuous recording
[EEG, event_codes, rec_name] = mi_load_set(data_file, event_mapping_confirmed, freq_range(2));
fprintf('\n========== Within-Block CSP-LDA Baseline (B1): %s ==========\n', rec_name);

% 2. Band-pass filter (8-30 Hz) and common average reference
EEG = pop_eegfiltnew(EEG, 'locutoff', freq_range(1), 'hicutoff', freq_range(2), 'plotfreqz', 0);
EEG = pop_reref(EEG, [], 'keepref', 'off');

% 3. Extract Block 1 trials and split chronologically (first 80% / last 20%)
[trials, labels] = mi_extract_trials(EEG, event_codes, [111, 112], time_win);
num_trials = numel(labels);
split_idx  = floor(num_trials * train_frac);

if split_idx < 4 || split_idx >= num_trials
    error('mi:InsufficientTrials', ...
        'Block 1 requires enough valid trials for an 80/20 chronological split (found %d).', num_trials);
end

train_trials = trials(1:split_idx);
y_train      = labels(1:split_idx);
test_trials  = trials(split_idx+1:end);
y_test       = labels(split_idx+1:end);
mi_check_split_labels(y_train, y_test);

% 4. Fit regularized CSP on the training split and standardize features
csp_filters = mi_fit_csp(train_trials, y_train, m_pairs, gamma_csp);
X_train_raw = mi_csp_features(train_trials, csp_filters);
X_test_raw  = mi_csp_features(test_trials,  csp_filters);
[X_train, X_test] = mi_standardize(X_train_raw, X_test_raw);

% 5. Train regularized LDA and evaluate on the chronological holdout
lda_model  = fitcdiscr(X_train, y_train, 'DiscrimType', 'linear', 'Gamma', gamma_lda);
pred_train = predict(lda_model, X_train);
pred_test  = predict(lda_model, X_test);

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

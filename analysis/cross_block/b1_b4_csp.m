function results = b1_b4_csp(data_file, event_mapping_confirmed)
%B1_B4_CSP Cross-block motor imagery EEG decoding (train Block 1, test Block 4).
%   RESULTS = B1_B4_CSP(DATA_FILE, EVENT_MAPPING_CONFIRMED) fits shrinkage-
%   regularized Common Spatial Patterns (CSP), feature standardization, and a
%   regularized Linear Discriminant Analysis (LDA) decoder on Block 1 training
%   trials (111 = left, 112 = right) and evaluates transfer to Block 4
%   post-test trials (141 = left, 142 = right) in the same continuous recording.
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
freq_range = [8, 30];   % Sensorimotor mu/beta passband (Hz)
time_win   = [0.2, 3.0]; % Post-cue imagery analysis window (s)
m_pairs    = 3;         % CSP spatial filter pairs (2*m_pairs features)
gamma_csp  = 0.1;       % Covariance shrinkage intensity
gamma_lda  = 0.1;       % Regularized LDA shrinkage intensity

% 1. Load and validate continuous recording
[EEG, event_codes, rec_name] = mi_load_set(data_file, event_mapping_confirmed, freq_range(2));
fprintf('\n========== Cross-Block Transfer (B1 -> B4): %s ==========\n', rec_name);

% 2. Band-pass filter (8-30 Hz) and common average reference
EEG = pop_eegfiltnew(EEG, 'locutoff', freq_range(1), 'hicutoff', freq_range(2), 'plotfreqz', 0);
EEG = pop_reref(EEG, [], 'keepref', 'off');

% 3. Extract Block 1 (training) and Block 4 (retention post-test) trials
[train_trials, y_train] = mi_extract_trials(EEG, event_codes, [111, 112], time_win);
[test_trials,  y_test]  = mi_extract_trials(EEG, event_codes, [141, 142], time_win);

if isempty(y_train) || isempty(y_test)
    error('mi:MissingBlockTrials', ...
        'Recording must contain valid Block 1 (111/112) and Block 4 (141/142) trials.');
end
mi_check_split_labels(y_train, y_test);

% 4. Fit regularized CSP on Block 1 only and extract log-variance features
csp_filters = mi_fit_csp(train_trials, y_train, m_pairs, gamma_csp);
X_train_raw = mi_csp_features(train_trials, csp_filters);
X_test_raw  = mi_csp_features(test_trials,  csp_filters);
[X_train, X_test] = mi_standardize(X_train_raw, X_test_raw);

% 5. Train regularized LDA on Block 1 and evaluate on Block 4
lda_model  = fitcdiscr(X_train, y_train, 'DiscrimType', 'linear', 'Gamma', gamma_lda);
pred_train = predict(lda_model, X_train);
pred_test  = predict(lda_model, X_test);

train_acc = mean(pred_train == y_train) * 100;
test_acc  = mean(pred_test  == y_test)  * 100;
conf_mat  = confusionmat(y_test, pred_test, 'Order', [1; 2]);

fprintf('    B1 training trials : %d (accuracy: %.2f%%)\n', numel(y_train), train_acc);
fprintf('    B4 post-test trials: %d (accuracy: %.2f%%)\n', numel(y_test),  test_acc);
fprintf('    B4 confusion matrix (rows = true [Left; Right], cols = predicted):\n');
disp(conf_mat);

results = struct( ...
    'recording', rec_name, ...
    'n_train', numel(y_train), ...
    'n_test', numel(y_test), ...
    'train_acc', train_acc, ...
    'test_acc', test_acc, ...
    'confusion_matrix', conf_mat);
end

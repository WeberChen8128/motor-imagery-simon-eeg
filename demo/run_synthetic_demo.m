function summary = run_synthetic_demo()
%RUN_SYNTHETIC_DEMO End-to-end smoke test and demo using synthetic MI-EEG data.
%   SUMMARY = RUN_SYNTHETIC_DEMO() verifies the input safety guards, generates
%   a synthetic continuous EEGLAB recording under local/, and runs all three
%   motor imagery decoding pipelines without requiring any participant data.

demo_dir  = fileparts(mfilename('fullpath'));
repo_root = fileparts(demo_dir);

addpath(fullfile(repo_root, 'analysis', 'utils'));
addpath(fullfile(repo_root, 'analysis', 'cross_block'));
addpath(fullfile(repo_root, 'analysis', 'csp_lda'));
addpath(fullfile(repo_root, 'analysis', 'bandpower'));
addpath(demo_dir);

fprintf('=== 1. Running protocol and input guard assertions ===\n');
run_guard_self_tests();
fprintf('    All input, BioSemi offset, boundary, and protocol guard checks passed.\n\n');

fprintf('=== 2. Generating synthetic continuous EEG recording ===\n');
set_path = generate_synthetic_eeg(fullfile(repo_root, 'local'), 42);

fprintf('\n=== 3. Running decoding pipelines ===\n');
summary = struct();
summary.cross_block_csp = b1_b4_csp(set_path, true);
summary.within_b1_csp   = cspmi(set_path, true);
summary.within_b1_spec  = freqbd(set_path, true);

fprintf('\n=== Demo Summary (Synthetic Recording) ===\n');
fprintf('  Cross-block CSP-LDA (B1 -> B4) : %.2f%% test accuracy (%d train / %d test)\n', ...
    summary.cross_block_csp.test_acc, summary.cross_block_csp.n_train, summary.cross_block_csp.n_test);
fprintf('  Within-B1 CSP-LDA   (80/20)    : %.2f%% test accuracy (%d train / %d test)\n', ...
    summary.within_b1_csp.test_acc, summary.within_b1_csp.n_train, summary.within_b1_csp.n_test);
fprintf('  Within-B1 Spectral  (80/20)    : %.2f%% test accuracy (%d train / %d test)\n', ...
    summary.within_b1_spec.test_acc, summary.within_b1_spec.n_train, summary.within_b1_spec.n_test);
end

function run_guard_self_tests()
mock_eeg = struct();
mock_eeg.srate = 250;
mock_eeg.data  = randn(8, 2000);
mock_eeg.event = struct( ...
    'type', {65280 + 111, 'boundary', 65280 + 112}, ...
    'latency', {100, 900, 1100});

% Check 1: Unconfirmed mapping must throw mi:MappingUnconfirmed
threw_unconfirmed = false;
try
    mi_check_input(mock_eeg, false, 30);
catch ME
    threw_unconfirmed = strcmp(ME.identifier, 'mi:MappingUnconfirmed');
end
assert(threw_unconfirmed, 'Expected mi:MappingUnconfirmed when mapping flag is false.');

% Check 2: BioSemi 16-bit status codes normalize to 111/112 while preserving boundary NaN
codes = mi_check_input(mock_eeg, true, 30);
assert(isequal(codes([1, 3]), [111, 112]) && isnan(codes(2)), ...
    'BioSemi status offset normalization failed.');

% Check 3: Boundary crossing window is rejected while clean window is accepted
assert(~mi_window_valid(mock_eeg, 800, 1000), 'Window crossing boundary should be invalid.');
assert(mi_window_valid(mock_eeg, 100, 500),   'Clean in-range window should be valid.');

% Check 4: Expanded 4-condition protocol code (113) must throw mi:IncompatibleMapping
bad_eeg = mock_eeg;
bad_eeg.event(end+1) = struct('type', 113, 'latency', 1500);
threw_incompatible = false;
try
    mi_check_input(bad_eeg, true, 30);
catch ME
    threw_incompatible = strcmp(ME.identifier, 'mi:IncompatibleMapping');
end
assert(threw_incompatible, 'Expected mi:IncompatibleMapping when code 113 is present.');
end

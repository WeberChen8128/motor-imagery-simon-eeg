function X_feat = mi_csp_features(trials, filters)
%MI_CSP_FEATURES Compute log-variance features of spatially filtered EEG trials.
%   X_FEAT = MI_CSP_FEATURES(TRIALS, FILTERS) projects each (channels x samples)
%   matrix in TRIALS onto the spatial filters (rows of FILTERS) and returns an
%   N-by-F matrix of log-variances across time.

num_trials = numel(trials);
num_feat = size(filters, 1);
X_feat = zeros(num_trials, num_feat);

for i = 1:num_trials
    projected = filters * double(trials{i});
    band_var = var(projected, 0, 2);
    if any(~isfinite(band_var)) || any(band_var <= 0)
        error('mi:DegenerateProjection', ...
            'Nonpositive or nonfinite projected variance on trial %d.', i);
    end
    X_feat(i, :) = log(band_var)';
end
end

function filters = mi_fit_csp(train_trials, train_labels, m, gamma_csp)
%MI_FIT_CSP Fit shrinkage-regularized Common Spatial Pattern (CSP) filters.
%   FILTERS = MI_FIT_CSP(TRAIN_TRIALS, TRAIN_LABELS, M, GAMMA_CSP) estimates
%   2*M spatial filters (rows of FILTERS) separating class 1 and class 2
%   trials. Trial covariances are mean-centered across time, normalized by
%   trace, averaged within each class, and shrunk toward a scaled identity
%   matrix (Blankertz et al., 2008) with shrinkage parameter GAMMA_CSP in [0, 1).

if ~isscalar(m) || m < 1 || m ~= round(m)
    error('mi:InvalidFilterCount', 'CSP pair count m must be a positive integer.');
end
if ~isscalar(gamma_csp) || ~isfinite(gamma_csp) || gamma_csp < 0 || gamma_csp >= 1
    error('mi:InvalidShrinkage', 'CSP shrinkage gamma_csp must lie in [0, 1).');
end
if isempty(train_trials) || numel(train_trials) ~= numel(train_labels)
    error('mi:InvalidTrials', 'Training trials and labels must be non-empty and equal in length.');
end

train_labels = train_labels(:);
idx1 = find(train_labels == 1);
idx2 = find(train_labels == 2);
if numel(idx1) < 2 || numel(idx2) < 2
    error('mi:InsufficientClassSamples', 'CSP training requires at least two trials per class.');
end

num_chan = size(train_trials{1}, 1);
if num_chan < 2 * m
    error('mi:TooFewChannels', ...
        'Channel count (%d) must be at least 2*m (%d) for CSP.', num_chan, 2 * m);
end

C1 = compute_class_covariance(train_trials(idx1), num_chan, gamma_csp);
C2 = compute_class_covariance(train_trials(idx2), num_chan, gamma_csp);

[V, D] = eig(C1, C1 + C2);
eigenvalues = real(diag(D));
V = real(V);
[~, sort_idx] = sort(eigenvalues, 'descend');
V = V(:, sort_idx);

W = V';
filters = W([1:m, end-m+1:end], :);
end

function C = compute_class_covariance(class_trials, num_chan, gamma_csp)
C = zeros(num_chan, num_chan);
for i = 1:numel(class_trials)
    X = double(class_trials{i});
    X = X - mean(X, 2);
    cov_trial = X * X';
    tr = trace(cov_trial);
    if ~isfinite(tr) || tr <= eps(tr)
        error('mi:ZeroVarianceTrial', 'Encountered a flat or nonfinite training trial.');
    end
    C = C + cov_trial / tr;
end
C = C / numel(class_trials);
C = 0.5 * (C + C');

scale = trace(C) / num_chan;
C = (1 - gamma_csp) * C + gamma_csp * scale * eye(num_chan);
C = 0.5 * (C + C');
end

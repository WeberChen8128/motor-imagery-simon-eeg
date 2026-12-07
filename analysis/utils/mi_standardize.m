function [X_train_norm, X_test_norm, mu, sigma] = mi_standardize(X_train, X_test)
%MI_STANDARDIZE Z-score features using training-set mean and standard deviation.
%   [X_TRAIN_NORM, X_TEST_NORM, MU, SIGMA] = MI_STANDARDIZE(X_TRAIN, X_TEST)
%   estimates feature-wise mean MU and sample standard deviation SIGMA on
%   X_TRAIN only, replaces zero standard deviations with 1, and applies the
%   transformation to both X_TRAIN and X_TEST without data leakage.

if isempty(X_train) || isempty(X_test) || size(X_train, 2) ~= size(X_test, 2)
    error('mi:InvalidFeatureDims', 'Training and test feature matrices must have matching columns.');
end
if any(~isfinite(X_train(:))) || any(~isfinite(X_test(:)))
    error('mi:NonfiniteFeatures', 'Feature matrix contains NaN or Inf values.');
end

mu = mean(X_train, 1);
sigma = std(X_train, 0, 1);
sigma(sigma == 0) = 1;

X_train_norm = (X_train - mu) ./ sigma;
X_test_norm  = (X_test - mu) ./ sigma;
end

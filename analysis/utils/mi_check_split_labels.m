function mi_check_split_labels(y_train, y_test)
%MI_CHECK_SPLIT_LABELS Verify binary class presence in training and test splits.
%   MI_CHECK_SPLIT_LABELS(Y_TRAIN, Y_TEST) ensures at least two samples per
%   class (1 and 2) in Y_TRAIN and at least one sample per class in Y_TEST.

y_train = y_train(:);
y_test  = y_test(:);

if sum(y_train == 1) < 2 || sum(y_train == 2) < 2 || ...
        sum(y_test == 1) < 1 || sum(y_test == 2) < 1
    error('mi:InsufficientSplitClasses', ...
        'Training requires at least two trials per class and testing requires both classes.');
end
end

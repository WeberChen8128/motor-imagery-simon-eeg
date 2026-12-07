function [trials, labels] = mi_extract_trials(EEG, event_codes, class_codes, time_win)
%MI_EXTRACT_TRIALS Slice continuous EEG around two-class event markers.
%   [TRIALS, LABELS] = MI_EXTRACT_TRIALS(EEG, EVENT_CODES, CLASS_CODES, TIME_WIN)
%   extracts fixed-length windows [TIME_WIN(1), TIME_WIN(2)] (in seconds
%   relative to cue onset) for events matching CLASS_CODES = [LEFT_CODE, RIGHT_CODE].
%   Windows out of bounds or crossing EEGLAB 'boundary' events are skipped.
%   Returns TRIALS as an N-by-1 cell array of (channels x samples) matrices
%   and LABELS as an N-by-1 column vector with values 1 (left) and 2 (right).

if numel(class_codes) ~= 2 || class_codes(1) == class_codes(2)
    error('mi:InvalidClassCodes', 'Expected two distinct event codes [left_code, right_code].');
end
if numel(time_win) ~= 2 || any(~isfinite(time_win)) || time_win(2) <= time_win(1)
    error('mi:InvalidTimeWindow', 'Expected finite time_win [t_start, t_end] with t_end > t_start.');
end

offset_start = round(time_win(1) * EEG.srate);
offset_end   = round(time_win(2) * EEG.srate);
if offset_end <= offset_start
    error('mi:WindowTooShort', 'Analysis window must span at least two samples.');
end

trials = {};
labels = zeros(0, 1);

for cevent = 1:numel(event_codes)
    etype = event_codes(cevent);
    if etype ~= class_codes(1) && etype ~= class_codes(2)
        continue;
    end

    lat = round(EEG.event(cevent).latency);
    win_s = lat + offset_start;
    win_e = lat + offset_end;

    if ~mi_window_valid(EEG, win_s, win_e)
        warning('mi:SkippedWindow', ...
            'Skipping event %d (code %d): window [%d, %d] is out of range or crosses a boundary.', ...
            cevent, etype, win_s, win_e);
        continue;
    end

    trials{end+1, 1} = double(EEG.data(:, win_s:win_e)); %#ok<AGROW>
    if etype == class_codes(1)
        labels(end+1, 1) = 1; %#ok<AGROW>
    else
        labels(end+1, 1) = 2; %#ok<AGROW>
    end
end
end

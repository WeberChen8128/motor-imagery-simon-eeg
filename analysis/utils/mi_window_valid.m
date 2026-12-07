function valid = mi_window_valid(EEG, first_sample, last_sample)
%MI_WINDOW_VALID Check sample bounds and exclude intervals crossing boundaries.
%   VALID = MI_WINDOW_VALID(EEG, FIRST_SAMPLE, LAST_SAMPLE) returns true when
%   [FIRST_SAMPLE, LAST_SAMPLE] lies within the continuous recording and does
%   not span an EEGLAB 'boundary' discontinuity event.
valid = isscalar(first_sample) && isscalar(last_sample) && ...
    isfinite(first_sample) && isfinite(last_sample) && ...
    first_sample == round(first_sample) && last_sample == round(last_sample) && ...
    first_sample >= 1 && last_sample <= size(EEG.data, 2) && last_sample > first_sample;
if ~valid, return; end
for cevent = 1:numel(EEG.event)
    etype = EEG.event(cevent).type;
    if (ischar(etype) || (isstring(etype) && isscalar(etype))) && strcmpi(strtrim(etype), 'boundary')
        lat = EEG.event(cevent).latency;
        if ~isnumeric(lat) || ~isscalar(lat) || ~isfinite(lat)
            error('mi:InvalidBoundary', 'Boundary event has an invalid latency.');
        end
        if lat >= first_sample && lat <= last_sample
            valid = false;
            return;
        end
    end
end
end

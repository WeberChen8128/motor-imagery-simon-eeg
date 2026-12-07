function event_codes = mi_check_input(EEG, event_mapping_confirmed, max_frequency)
%MI_CHECK_INPUT Validate continuous EEGLAB structure and two-condition trigger codes.
%   EVENT_CODES = MI_CHECK_INPUT(EEG, EVENT_MAPPING_CONFIRMED, MAX_FREQUENCY)
%   verifies continuous 2-D EEG data, Nyquist sampling rate adequacy, event
%   table integrity, BioSemi 16-bit status offsets (65280-65535), and absence
%   of four-condition protocol markers before binary left/right decoding.
if ~isequal(event_mapping_confirmed, true)
    error('mi:MappingUnconfirmed', 'Confirm the two-condition mapping in docs/event_mapping.md first.');
end
if ~isfield(EEG, 'data') || ~isnumeric(EEG.data) || ~isreal(EEG.data) || ...
        ndims(EEG.data) ~= 2 || isempty(EEG.data) || any(~isfinite(EEG.data(:)))
    error('mi:InvalidData', 'Expected finite, real, continuous channels-by-samples EEG data.');
end
if ~isfield(EEG, 'srate') || ~isnumeric(EEG.srate) || ~isscalar(EEG.srate) || ...
        ~isfinite(EEG.srate) || EEG.srate <= 2*max_frequency
    error('mi:InvalidRate', 'Sampling rate must exceed twice the highest analysis frequency.');
end
if ~isfield(EEG, 'event') || isempty(EEG.event) || ...
        ~isfield(EEG.event, 'type') || ~isfield(EEG.event, 'latency')
    error('mi:MissingEvents', 'Expected event type and latency fields.');
end
event_codes = NaN(1, numel(EEG.event));
for cevent = 1:numel(EEG.event)
    etype = EEG.event(cevent).type;
    if ischar(etype) || (isstring(etype) && isscalar(etype))
        if strcmpi(strtrim(etype), 'boundary'), continue; end
        etype = str2double(etype);
    end
    if ~isnumeric(etype) || ~isscalar(etype) || ~isfinite(etype) || etype ~= round(etype)
        error('mi:InvalidEvent', 'Expected numeric event codes; renamed events need a verified mapping.');
    end
    if etype >= 65280 && etype <= 65535, etype = etype - 65280; end
    if etype < 0 || etype > 255
        error('mi:InvalidEvent', 'Unsupported event code range; do not subtract offsets blindly.');
    end
    lat = EEG.event(cevent).latency;
    if ~isnumeric(lat) || ~isscalar(lat) || ~isfinite(lat) || lat < 1 || lat > size(EEG.data, 2)
        error('mi:InvalidLatency', 'Event latency is not a finite sample index inside the recording.');
    end
    event_codes(cevent) = etype;
end
if any(ismember(event_codes, [113 114 143 144 151 152 153 154]))
    error('mi:IncompatibleMapping', 'Detected codes from an unsupported mapping; do not classify 111/112 as left/right.');
end
if ~all(ismember([111 112], event_codes))
    error('mi:MissingClasses', 'Both B1 classes (111/112 in the confirmed mapping) are required.');
end
end

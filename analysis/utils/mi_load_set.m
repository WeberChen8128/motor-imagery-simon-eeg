function [EEG, event_codes, rec_name] = mi_load_set(data_file, event_mapping_confirmed, max_frequency)
%MI_LOAD_SET Validate path, load a continuous EEGLAB .set file, and check triggers.
%   [EEG, EVENT_CODES, REC_NAME] = MI_LOAD_SET(DATA_FILE, EVENT_MAPPING_CONFIRMED, MAX_FREQUENCY)
%   ensures the two-condition trigger mapping has been confirmed, loads a
%   single continuous EEGLAB dataset, and validates its structure and events.

if ~isequal(event_mapping_confirmed, true)
    error('mi:MappingUnconfirmed', ...
        'Confirm the two-condition protocol in docs/event_mapping.md before running.');
end

if ~(ischar(data_file) || (isstring(data_file) && isscalar(data_file)))
    error('mi:InvalidPath', 'Set data_file to the full path of one local .set file.');
end
data_file = strtrim(char(data_file));

filesin = dir(data_file);
if isempty(data_file) || numel(filesin) ~= 1 || filesin(1).isdir || ...
        ~endsWith(lower(data_file), '.set')
    error('mi:InvalidPath', 'Set data_file to an existing single local .set file.');
end

rec_name = filesin(1).name;
EEG = pop_loadset('filename', rec_name, 'filepath', filesin(1).folder);
event_codes = mi_check_input(EEG, event_mapping_confirmed, max_frequency);
end

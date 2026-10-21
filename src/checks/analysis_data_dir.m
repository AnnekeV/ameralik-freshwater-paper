function d = analysis_data_dir()
%ANALYSIS_DATA_DIR  Folder with the Ameralik observations (data/interim of the
% fjord_modelling_ameralik repo), resolved without hardcoding one machine:
%   1. environment variable FJORD_ANALYSIS_DIR (root of fjord_modelling_ameralik)
%   2. AV's OneDrive (NIOZ shared library) location
% Errors with a message naming what is missing if neither exists.

candidates = {};
envRoot = getenv('FJORD_ANALYSIS_DIR');
if ~isempty(envRoot)
    candidates{end+1} = envRoot;
end
candidates{end+1} = fullfile(getenv('HOME'), 'Library', 'CloudStorage', ...
    'OneDrive-SharedLibraries-NIOZ', 'PhD Anneke Vries - General', 'fjord_modelling_ameralik');

for k = 1:numel(candidates)
    d = fullfile(candidates{k}, 'data', 'interim');
    if isfile(fullfile(d, 'Ameralik_AM5.mat'))
        return
    end
end
error(['Could not find data/interim/Ameralik_AM5.mat. Set FJORD_ANALYSIS_DIR to the root of ', ...
       'the fjord_modelling_ameralik repo (github.com/AnnekeV/fjord_modelling_ameralik); ', ...
       'its data/ folder is not in git and must be copied from AV. Tried: %s'], ...
       strjoin(candidates, ' | '));
end

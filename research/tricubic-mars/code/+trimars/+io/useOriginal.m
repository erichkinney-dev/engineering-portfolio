function pkgDir = useOriginal(version)
%USEORIGINAL Add an original cubic MARS package to the MATLAB path, or remove it.
%   pkgDir = trimars.io.useOriginal('2020-02') adds package B (the default).
%   pkgDir = trimars.io.useOriginal('2019-10') adds package A.
%   trimars.io.useOriginal('off') removes both.
%
%   Both packages define functions with the same names, so adding one first
%   removes the other. Returns the package root folder ('' for 'off').

arguments
    version (1,:) char {mustBeMember(version, {'2020-02', '2019-10', 'off'})} = '2020-02'
end

root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'original');
for v = {'2020-02', '2019-10'}
    removeTree(fullfile(root, v{1}));
end

pkgDir = '';
if strcmp(version, 'off')
    return;
end
pkgDir = fullfile(root, version);
dirs = strsplit(genpath(pkgDir), pathsep);
keep = ~cellfun(@isempty, dirs) & ~contains(dirs, [filesep 'results']) ...
    & ~contains(dirs, [filesep 'doc']);
addpath(dirs{keep});
end

function removeTree(pkgDir)
onPath = strsplit(path, pathsep);
inTree = startsWith(onPath, pkgDir);
if any(inTree)
    rmpath(onPath{inTree});
end
end

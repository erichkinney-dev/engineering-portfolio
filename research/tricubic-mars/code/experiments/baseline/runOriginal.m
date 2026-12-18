function out = runOriginal(tid, opts)
%RUNORIGINAL Run one test of an original cubic MARS package (baseline).
%   out = runOriginal(tid) runs test tid of testFactoryCubicMARS from package
%   2020-02 with plotting off, and saves errors and timings to
%   results/raw/baseline/<factory>_t<tid>_g<nGrids>[_<tag>].mat.
%
%   Name-value options:
%     Factory     factory function name (default 'testFactoryCubicMARS')
%     Version     '2020-02' (default) or '2019-10'
%     NGrids      number of grids (default: the factory's value)
%     PlotStride  0 disables plotting (default); [] keeps the factory's
%                 pltStride0, drawing invisible figures saved to a temp folder.
%                 Plotting calls cutCells, which modifies the splines, so it
%                 can change the evolution.
%     WorkDir     folder to run in; 'package' uses the package's
%                 interfaceTracking folder (needed by factories that read
%                 data files by relative path, e.g. panda). Default: a temp
%                 folder, so the driver's relative ../results writes stay out
%                 of original/.
%     Profile     true runs under the MATLAB profiler and writes a summary
%     Tag         text appended to the output file name

arguments
    tid (1,1) double {mustBeInteger, mustBePositive}
    opts.Factory (1,:) char = 'testFactoryCubicMARS'
    opts.Version (1,:) char = '2020-02'
    opts.NGrids double = []
    opts.PlotStride double = 0
    opts.Profile (1,1) logical = false
    opts.Tag (1,:) char = ''
    opts.WorkDir (1,:) char = ''
end

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
outDir = fullfile(root, 'results', 'raw', 'baseline');
if ~isfolder(outDir)
    mkdir(outDir);
end

% The package is put on the path by useOriginal, so the driver's own relative
% addpath calls are redundant; silence their warnings when run elsewhere.
oldDir = pwd;
oldVis = get(groot, 'defaultFigureVisible');
oldWarn = warning('off', 'MATLAB:mpath:nameNonexistentOrNotADirectory');
pkgDir = trimars.io.useOriginal(opts.Version);
tests = feval(opts.Factory);
if ~isempty(opts.NGrids)
    tests(tid).nGrids = opts.NGrids;
end
if ~isempty(opts.PlotStride)
    tests(tid).pltStride0 = opts.PlotStride;
end
factory = @() tests;

% trackInterface requires a non-empty saveFig and writes plots to
% ../results/<saveFig>/ relative to the current folder.
if strcmp(opts.WorkDir, 'package')
    workDir = '';
    runDir = fullfile(pkgDir, 'interfaceTracking');
else
    workDir = opts.WorkDir;
    if isempty(workDir)
        workDir = tempname;
    end
    runDir = fullfile(workDir, 'interfaceTracking');
    mkdir(runDir);
    mkdir(fullfile(workDir, 'results', tests(tid).saveFig));
end
restore = onCleanup(@() restoreState(oldDir, oldVis, oldWarn, workDir, opts.WorkDir));
cd(runDir);
set(groot, 'defaultFigureVisible', 'off');

if opts.Profile
    profile('clear');
    profile('on');
end
cpu0 = cputime;
wall0 = tic;
[ercVolOne, ercVolMax, timeTaken] = testTrackInterface(factory, tid, 0);
wallTime = toc(wall0);
cpuTime = cputime - cpu0;
close all;

out = struct('tid', tid, 'factory', opts.Factory, 'version', opts.Version, ...
    'test', tests(tid), 'ercVolOne', ercVolOne(1).val, 'ercVolMax', ercVolMax(1).val, ...
    'trackCpuPerGrid', timeTaken(:, 1), 'wallTime', wallTime, 'cpuTime', cpuTime, ...
    'matlab', version, 'threads', maxNumCompThreads, 'date', string(datetime('now')));

name = sprintf('%s_t%d_g%d', opts.Factory, tid, tests(tid).nGrids);
if ~isempty(opts.Tag)
    name = [name '_' opts.Tag];
end
if opts.Profile
    profile('off');
    prof = profile('info');
    summarizeProfile(prof, fullfile(outDir, [name '_profile.md']), wallTime);
    save(fullfile(outDir, [name '_profile.mat']), 'prof');
end
save(fullfile(outDir, [name '.mat']), '-struct', 'out');

fprintf('\n[%s] wall %.1f s, cpu %.1f s\n', name, wallTime, cpuTime);
fprintf('  1-norm  : %s\n', sprintf('%.2e ', out.ercVolOne));
fprintf('  max-norm: %s\n', sprintf('%.2e ', out.ercVolMax));
end

function restoreState(oldDir, oldVis, oldWarn, workDir, requestedWorkDir)
cd(oldDir);
set(groot, 'defaultFigureVisible', oldVis);
warning(oldWarn);
trimars.io.useOriginal('off');
% Remove the temp folder only if this function created it (the driver's
% addpath('../') put it on the path).
if isempty(requestedWorkDir) && isfolder(workDir)
    onPath = strsplit(path, pathsep);
    inTemp = startsWith(onPath, workDir);
    if any(inTemp)
        rmpath(onPath{inTemp});
    end
    rmdir(workDir, 's');
end
end

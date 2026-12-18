function T = tableE3(outFile)
%TABLEE3 E3 results: sensitivity to Delaunay mesh quality and to cutMesh Tol.
%   T = tableE3(outFile) reads results/raw/e3_t<id>_J<j>_S<s>_s<seed>.mat and
%   e3tol_t<id>_tol<k>.mat and writes to outFile (default
%   results/tables/e3_mesh_quality.md): per test and mesh setting, the worst
%   minimum angle over levels and seeds, the 1-norm rates (mean and range
%   over seeds), the spread of the finest-level 1-norm error, and the sum of
%   cutMesh consistency counters; then the tolerance sweep.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
raw = fullfile(root, 'results', 'raw');
if nargin < 1
    outFile = fullfile(root, 'results', 'tables', 'e3_mesh_quality.md');
end
tests = testFactoryTriMARS;
settings = {25, 3; 50, 3; 25, 0; 50, 0};
rows = {};
for S = tests'
    for q = 1:size(settings, 1)
        f = dir(fullfile(raw, sprintf('e3_t%d_J%d_S%d_s*.mat', S.origId, settings{q, :})));
        if isempty(f), continue; end
        R = []; RM = []; minAng = inf; eFine = []; mFine = []; checks = 0;
        for i = 1:numel(f)
            s = load(fullfile(f(i).folder, f(i).name));
            R = [R; s.rate1]; %#ok<AGROW>
            RM = [RM; s.rateMax]; %#ok<AGROW>
            minAng = min(minAng, min([s.levels.minAngle]));
            eFine(end+1) = s.err1(end); %#ok<AGROW>
            mFine(end+1) = s.errMax(end); %#ok<AGROW>
            for k = 1:numel(s.levels)
                ci = s.levels(k).cutInfo;
                checks = checks + ci.segmentConflicts + ci.alternationViolations + ci.statusConflicts;
            end
        end
        rateStr = rateSummary(R);
        rows(end+1, :) = {sprintf('%s o%d (%d)', S.name, S.orderOfSoln, S.origId), ...
            settings{q, 1}/100, settings{q, 2}, numel(f), minAng, rateStr, ...
            min(eFine), max(eFine), rateSummary(RM), min(mFine), max(mFine), checks}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'test', 'jitter', 'smooth', 'seeds', 'minAngle', ...
    'rates1', 'finestErrMin', 'finestErrMax', 'ratesMax', 'finestMaxMin', 'finestMaxMax', 'cutChecks'});

fid = fopen(outFile, 'w');
cl = onCleanup(@() fclose(fid));
fprintf(fid, '# E3: sensitivity to mesh quality\n\n');
fprintf(fid, 'Independent Delaunay meshes per level, one level coarser than the paper. ');
fprintf(fid, 'Rates: mean [min, max] over seeds, coarsest pair first.\n\n');
fprintf(fid, '| Test (orig) | jitter | smooth | seeds | min angle (deg) | 1-norm rates | finest 1-norm error (range) | max-norm rates | finest max-norm (range) | cutChecks |\n');
fprintf(fid, '|---|---:|---:|---:|---:|---|---|---|---|---:|\n');
for i = 1:height(T)
    fprintf(fid, '| %s | %.2f | %d | %d | %.1f | %s | %.2e - %.2e | %s | %.2e - %.2e | %d |\n', T.test{i}, ...
        T.jitter(i), T.smooth(i), T.seeds(i), T.minAngle(i), T.rates1{i}, ...
        T.finestErrMin(i), T.finestErrMax(i), T.ratesMax{i}, T.finestMaxMin(i), ...
        T.finestMaxMax(i), T.cutChecks(i));
end

fprintf(fid, '\n## cutMesh tolerance sweep (default mesh, Tol fixed as a multiple of the coarsest h)\n\n');
fprintf(fid, '| Test (orig) | Tol / h0 | 1-norm errors | vertex crossings (all levels) |\n|---|---|---|---:|\n');
for id = [3 16 24]
    for tl = [14 10 6]
        f = fullfile(raw, sprintf('e3tol_t%d_tol%d.mat', id, tl));
        if ~isfile(f), continue; end
        s = load(f);
        nv = sum(arrayfun(@(l) l.cutInfo.nVertexCrossings, s.levels));
        fprintf(fid, '| %d | 1e-%d | %s | %d |\n', id, tl, ...
            strjoin(arrayfun(@(e) sprintf('%.6e', e), s.err1, 'UniformOutput', false), ', '), nv);
    end
end
end

function s = rateSummary(R)
% mean [min, max] over seeds of each column of rates
s = strjoin(arrayfun(@(k) sprintf('%.2f [%.2f, %.2f]', mean(R(:,k)), min(R(:,k)), ...
    max(R(:,k))), 1:size(R, 2), 'UniformOutput', false), '; ');
end

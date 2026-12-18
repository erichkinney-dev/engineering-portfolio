function T = tableE1(outFile)
%TABLEE1 E1 results: SISC benchmarks on Delaunay meshes, several h_L scales.
%   T = tableE1(outFile) reads results/raw/e1_{del,delN}_t<id>_f<scale>.mat
%   (runTest with Coarser = 1) and writes a Markdown table with 1-norm and
%   max-norm errors and rates per test, factorHL scale and mesh type to
%   outFile (default results/tables/e1_delaunay.md). Rates below 90% of the
%   target order are marked with '*' (except at the eps floor). Returns a
%   table with one row per run.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
raw = fullfile(root, 'results', 'raw');
if nargin < 1
    outFile = fullfile(root, 'results', 'tables', 'e1_delaunay.md');
end
tests = testFactoryTriMARS;
scales = {'f050', 0.5; 'f100', 1; 'f200', 2};
meshes = {'del', 'independent'; 'delN', 'nested'};
rows = {};
for S = tests'
    for q = 1:size(scales, 1)
        for mm = 1:size(meshes, 1)
            f = fullfile(raw, sprintf('e1_%s_t%d_%s.mat', meshes{mm, 1}, S.origId, scales{q, 1}));
            if ~isfile(f), continue; end
            s = load(f);
            h0 = s.levels(1).h;
            [s1, sMax, ~, checks] = errorRow(s, S.orderOfSoln, strcmp(S.errEval, 'richardson'));
            rows(end+1, :) = {S.origId, S.name, S.orderOfSoln, S.factorHL*scales{q, 2}, ...
                meshes{mm, 2}, h0, numel(s.levels), s1, sMax, min(s.rate1), ...
                sum([s.levels.tTrack] + [s.levels.tCut] + [s.levels.tMesh]), checks}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'origId', 'test', 'order', 'factorHL', 'mesh', ...
    'h0', 'levels', 'err1', 'errMax', 'minRate1', 'wall_s', 'cutChecks'});
fid = fopen(outFile, 'w');
cl = onCleanup(@() fclose(fid));
fprintf(fid, '# E1: SISC benchmarks on Delaunay meshes\n\n');
fprintf(fid, 'Errors per level (coarsest first, h0 = coarsest h) with rates between levels. ');
fprintf(fid, 'Rates under 90%% of the target order are marked *. cutChecks: sum of cutMesh ');
fprintf(fid, 'consistency counters over all levels (0 = clean); INVALID marks a level whose cut was inconsistent (the tracked curve was no longer simple) or whose volume fractions left [0, 1].\n\n');
fprintf(fid, '| Test (orig) | order | factorHL | mesh | h0 | 1-norm & rates | max-norm & rates | wall (s) | cutChecks |\n');
fprintf(fid, '|---|---:|---:|---|---:|---|---|---:|---:|\n');
for i = 1:height(T)
    fprintf(fid, '| %s (%d) | %d | %.3g | %s | 1/%d | %s | %s | %.1f | %d |\n', T.test{i}, ...
        T.origId(i), T.order(i), T.factorHL(i), T.mesh{i}, round(1/T.h0(i)), T.err1{i}, ...
        T.errMax{i}, T.wall_s(i), T.cutChecks(i));
end
end


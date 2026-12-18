function T = tableE4(outFile)
%TABLEE4 E4 results: bird and panda on Delaunay meshes.
%   T = tableE4(outFile) reads results/raw/e4_del_t<id>.mat (ids 101-103 bird,
%   111-113 panda) and writes 1-norm and max-norm errors with rates to outFile
%   (default results/tables/e4_complex_shapes.md), marking invalid levels as
%   errorRow does.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin < 1
    outFile = fullfile(root, 'results', 'tables', 'e4_complex_shapes.md');
end
tests = testFactoryTriMARS;
rows = {};
for id = [101 102 103 111 112 113]
    f = fullfile(root, 'results', 'raw', sprintf('e4_del_t%d.mat', id));
    if ~isfile(f), continue; end
    s = load(f);
    S = tests([tests.origId] == id);
    [s1, sMax, ~, checks] = errorRow(s, S.orderOfSoln, false);
    rows(end+1, :) = {S.name, id, S.orderOfSoln, S.factorHL, round(1/s.levels(1).h), ...
        s1, sMax, max([s.levels.nMarkers]), ...
        sum([s.levels.tTrack] + [s.levels.tCut] + [s.levels.tMesh]), checks}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'shape', 'id', 'order', 'factorHL', 'N0', 'err1', ...
    'errMax', 'maxMarkers', 'wall_s', 'cutChecks'});
fid = fopen(outFile, 'w');
cl = onCleanup(@() fclose(fid));
fprintf(fid, '# E4: complex shapes on Delaunay meshes (vortex flow, T = 8)\n\n');
fprintf(fid, 'Errors against the exact cut of the reference splines at t = T, coarsest level first. ');
fprintf(fid, 'INVALID: the tracked curves crossed (cutMesh counters nonzero).\n\n');
fprintf(fid, '| Shape (id) | order | factorHL | h0 | 1-norm & rates | max-norm & rates | markers (finest) | wall (s) | cutChecks |\n');
fprintf(fid, '|---|---:|---:|---:|---|---|---:|---:|---:|\n');
for i = 1:height(T)
    fprintf(fid, '| %s (%d) | %d | %.3g | 1/%d | %s | %s | %d | %.1f | %d |\n', T.shape{i}, T.id(i), ...
        T.order(i), T.factorHL(i), T.N0(i), T.err1{i}, T.errMax{i}, T.maxMarkers(i), ...
        T.wall_s(i), T.cutChecks(i));
end
end

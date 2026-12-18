function T = compareGate(outFile)
%COMPAREGATE Original baseline vs the new pipeline on three mesh types.
%   T = compareGate(outFile) reads results/raw/baseline/testFactoryCubicMARS_t*_g*.mat
%   (experiments/baseline/runOriginal) and results/raw/new_{cart,del,delN}_t*.mat
%   (runTest), and writes a Markdown table of 1-norm errors, rates and wall
%   times for every benchmark of testFactoryTriMARS to outFile (default
%   results/tables/gate_comparison.md). Missing runs are shown as '-'.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
raw = fullfile(root, 'results', 'raw');
if nargin < 1
    outFile = fullfile(root, 'results', 'tables', 'gate_comparison.md');
end
if ~isfolder(fileparts(outFile)), mkdir(fileparts(outFile)); end
tests = testFactoryTriMARS;
kinds = {'original', 'new, Cartesian', 'new, Delaunay', 'new, nested Delaunay'};
rows = {};
for S = tests'
    id = S.origId;
    for q = 1:4
        [e, r, wall] = load1(raw, q, id);
        rows(end+1, :) = {sprintf('%s o%d (%d)', S.name, S.orderOfSoln, id), kinds{q}, ...
            fmt(e, r), wall}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'test', 'run', 'errors_and_rates', 'wall_s'});
fid = fopen(outFile, 'w');
c = onCleanup(@() fclose(fid));
fprintf(fid, '# Decision gate: original vs grid-free pipeline\n\n');
fprintf(fid, '1-norm volume errors per level with rates between levels (original norm conventions).\n');
fprintf(fid, 'Wall time: whole test, all levels, one thread.\n\n');
fprintf(fid, '| Test (orig id) | Run | 1-norm errors & rates | Wall (s) |\n|---|---|---|---:|\n');
for i = 1:height(T)
    w = '-';
    if ~isnan(T.wall_s(i)), w = sprintf('%.1f', T.wall_s(i)); end
    fprintf(fid, '| %s | %s | %s | %s |\n', T.test{i}, T.run{i}, T.errors_and_rates{i}, w);
end
end

function [e, r, wall] = load1(raw, q, id)
e = []; r = []; wall = NaN;
switch q
    case 1
        f = dir(fullfile(raw, 'baseline', sprintf('testFactoryCubicMARS_t%d_g*.mat', id)));
        f = f(~contains({f.name}, 'prof') & ~contains({f.name}, 'plot'));
        if isempty(f), return; end
        g = cellfun(@(n) str2double(regexprep(n, '.*_g(\d+).*', '$1')), {f.name});
        [~, best] = max(g);                         % the run with the most grids
        f = f(best);
        s = load(fullfile(f.folder, f.name));
        v = s.ercVolOne(1, :);
        v = v(1:find(v ~= 0, 1, 'last'));
        e = v(1:2:end); r = v(2:2:end); wall = s.wallTime;
    otherwise
        tag = {'', 'new_cart_t', 'new_del_t', 'new_delN_t'};
        f = fullfile(raw, sprintf('%s%d.mat', tag{q}, id));
        if ~isfile(f), return; end
        s = load(f);
        e = s.err1; r = s.rate1;
        wall = sum([s.levels.tTrack] + [s.levels.tCut] + [s.levels.tMesh]);
end
end

function s = fmt(e, r)
if isempty(e)
    s = '-';
    return;
end
s = sprintf('%.2e', e(1));
for k = 1:numel(r)
    s = [s, sprintf(' & %.2f & %.2e', r(k), e(k+1))]; %#ok<AGROW>
end
end

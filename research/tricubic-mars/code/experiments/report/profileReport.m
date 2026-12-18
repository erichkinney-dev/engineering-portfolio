function T = profileReport(outFile)
%PROFILEREPORT Where the original package spends its time, by category.
%   T = profileReport(outFile) reads results/raw/baseline/*_prof_profile.mat
%   (profiles from runOriginal(..., 'Profile', true)), sums self time into
%   categories, and writes a Markdown table of percentages of the profiled
%   wall time to outFile (default results/perf/baseline_profile.md).

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin < 1
    outFile = fullfile(root, 'results', 'perf', 'baseline_profile.md');
end
if ~isfolder(fileparts(outFile)), mkdir(fileparts(outFile)); end
cats = {
    'grid coupling (per-step grid-line intersections)', {'intersectSplineWithGridLinesForBreaks', 'roots', 'regularizeMarkers'}
    'Curve Fitting toolbox overhead', {'fnbrk', 'ppbrk', 'ppmak', 'fnval', 'ppual', 'fncmb', 'fnder', 'fnint', 'fn2fm', 'pprfn', 'csape', 'spapi', 'fnrfn', 'spbrk', 'spmak', 'chckxywp', 'matconv'}
    'cut cells and areas (output step)', {'cutCells', 'assembleCellSplinegons', 'cellSplineSegmentsNew', 'splinegonArea', 'computeVofs', 'getparentchildren', 'BFS', 'inpolygon', 'locatePointsOnCellBdry', 'distanceAlongCellBdry'}
    'Runge-Kutta and velocity', {'explicitRungeKutta', 'velocityFactory'}
    };
files = dir(fullfile(root, 'results', 'raw', 'baseline', '*_prof_profile.mat'));
names = cell(numel(files), 1);
pct = zeros(numel(files), size(cats, 1) + 1);
wall = zeros(numel(files), 1);
for f = 1:numel(files)
    s = load(fullfile(files(f).folder, files(f).name));
    ft = s.prof.FunctionTable;
    total = [ft.TotalTime];
    self = total;
    for k = 1:numel(ft)
        if ~isempty(ft(k).Children)
            self(k) = total(k) - sum([ft(k).Children.TotalTime]);
        end
    end
    fn = {ft.FunctionName};
    top = strcmp(fn, 'testTrackInterface');
    wall(f) = max(total(top));
    for c = 1:size(cats, 1)
        hit = false(size(fn));
        for p = cats{c, 2}
            hit = hit | startsWith(fn, p{1});
        end
        pct(f, c) = 100*sum(self(hit))/wall(f);
    end
    pct(f, end) = 100 - sum(pct(f, 1:end-1));
    tok = regexp(files(f).name, 't(\d+)_g(\d+)', 'tokens', 'once');
    names{f} = sprintf('test %s, %s grids', tok{1}, tok{2});
end
T = array2table(pct, 'VariableNames', [strtrim(cellfun(@(s) strtok(s, '('), cats(:,1)', 'UniformOutput', false)), {'other'}], ...
    'RowNames', names);
fid = fopen(outFile, 'w');
cl = onCleanup(@() fclose(fid));
fprintf(fid, '# Original cubic MARS package: profile by category\n\n');
fprintf(fid, 'Self time as %% of profiled wall time (MATLAB R2026b, one thread, Apple M3 Max).\n\n');
fprintf(fid, '| Run | wall (s) |');
fprintf(fid, ' %s |', cats{:, 1}, 'other');
fprintf(fid, '\n|---|---:|%s\n', repmat('---:|', 1, size(cats, 1) + 1));
for f = 1:numel(files)
    fprintf(fid, '| %s | %.1f |%s\n', names{f}, wall(f), sprintf(' %.1f |', pct(f, :)));
end
end

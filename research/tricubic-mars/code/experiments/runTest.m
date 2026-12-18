function res = runTest(origId, opts)
%RUNTEST Run one benchmark of testFactoryTriMARS on a sequence of meshes.
%   res = runTest(origId) runs the benchmark with that original test number
%   on Delaunay meshes of the coarsest size and its refinements, and returns
%   errors, convergence rates and timings. Each level k:
%     1. grid-free initial curves with marker spacing mean(chdLenRange);
%     2. trimars.track.trackInterface from t0 to te with dt = Cr*h/uM;
%     3. volume fractions by trimars.clip.cutMesh on the level's mesh;
%     4. errors against trimars.ref.exactVofs (or Richardson extrapolation).
%   Error norms follow the original package: the 1-norm sums per-cell volume
%   errors above eps; the max-norm is the largest volume error divided by h
%   (Richardson: undivided); rates are log2 of successive error ratios.
%
%   Name-value options:
%     Mesh     'delaunay' (default) or 'cartesian' (cells are squares)
%     Nested   true: refine the coarsest Delaunay mesh 1-to-4 (required for
%              Richardson); false (default): an independent mesh per level
%     Jitter, Smooth, Seed   trimars.mesh.generate options
%     NGrids   number of levels (default: the factory's)
%     Coarser  extra levels added below the factory's coarsest grid
%              (default 0): N0 is halved and NGrids grows by one per level
%     FactorHLScale  multiplies the factory's factorHL (default 1)
%     Tol      cutMesh tolerance (default: cutMesh's)
%     Save     file name under results/raw/ to save res to ('' = no save)

arguments
    origId (1,1) double
    opts.Mesh (1,:) char {mustBeMember(opts.Mesh, {'delaunay', 'cartesian'})} = 'delaunay'
    opts.Nested (1,1) logical = false
    opts.Jitter (1,1) double = 0.25
    opts.Smooth (1,1) double = 3
    opts.Seed (1,1) double = 1
    opts.NGrids double = []
    opts.Coarser (1,1) double {mustBeInteger, mustBeNonnegative} = 0
    opts.FactorHLScale (1,1) double {mustBePositive} = 1
    opts.Tol double = []
    opts.Save (1,:) char = ''
end

tests = testFactoryTriMARS;
S = tests([tests.origId] == origId);
assert(isscalar(S), 'runTest:id', 'no benchmark with origId %d', origId);
nGrids = S.nGrids;
if ~isempty(opts.NGrids)
    nGrids = opts.NGrids;
end
S.N0 = S.N0 / S.r^opts.Coarser;
assert(S.N0 == round(S.N0), 'runTest:coarser', 'N0 is not divisible by r^Coarser');
nGrids = nGrids + opts.Coarser;
S.factorHL = S.factorHL * opts.FactorHLScale;
rich = strcmp(S.errEval, 'richardson');
if rich && strcmp(opts.Mesh, 'delaunay')
    opts.Nested = true;
end
W = S.domain(1,2) - S.domain(1,1);
vel = trimars.track.velocity(S.vel, S.velPar);
cutArgs = {};
if ~isempty(opts.Tol)
    cutArgs = {'Tol', opts.Tol};
end

lv = repmat(struct('h', 0, 'nMarkers', 0, 'nCells', 0, 'minAngle', NaN, 'cellVol', [], ...
    'errVol', [], 'cellXY', [], 'tTrack', 0, 'tCut', 0, 'tMesh', 0, 'cutInfo', []), nGrids, 1);
for k = 1:nGrids
    N = S.N0*S.r^(k-1);
    h = W/N;
    dt = S.Cr*h/S.uM;
    lens = S.factorHL*[1/S.rangeFactor, 1]*h^(S.orderOfSoln/S.orderOfSpline);

    tic;
    m = levelMesh(S, opts, k, N, h);
    lv(k).tMesh = toc;

    tic;
    c = trimars.track.initCurves(S.shapesT0, S.orderOfSpline, mean(lens));
    c = trimars.track.trackInterface(c, S.t0, S.te, dt, vel, lens, S.orderOfSoln, ...
        'SplineOrder', S.orderOfSpline);
    lv(k).tTrack = toc;

    tic;
    [vof, info] = trimars.clip.cutMesh(c, m, cutArgs{:});
    lv(k).tCut = toc;
    vol = accumarray(m.group, vof.*m.area);              % per cell
    lv(k).cellVol = vol;
    ctr = (m.P(m.T(:,1),:) + m.P(m.T(:,2),:) + m.P(m.T(:,3),:))/3;
    lv(k).cellXY = [accumarray(m.group, ctr(:,1).*m.area), ...
        accumarray(m.group, ctr(:,2).*m.area)]./accumarray(m.group, m.area);
    if ~rich
        ex = accumarray(m.group, trimars.ref.exactVofs(S.shapesTe, m).*m.area);
        lv(k).errVol = abs(vol - ex);
    end
    lv(k).h = h;
    lv(k).nMarkers = sum(arrayfun(@(cc) size(cc.pts, 2) - 1, c));
    lv(k).nCells = m.nCells;
    lv(k).minAngle = m.minAngle;
    lv(k).cutInfo = info;
    lv(k).parentCell = [];
    if isfield(m, 'coarseCell')
        lv(k).parentCell = m.coarseCell;
    end
    fprintf('  %s (orig %d) level %d: h = %.4g, %d markers, track %.2f s, cut %.2f s\n', ...
        S.name, S.origId, k, h, lv(k).nMarkers, lv(k).tTrack, lv(k).tCut);
end

if rich
    [e1, em] = richardson(lv, S.r);
else
    [e1, em] = exactNorms(lv);
end
res = struct('test', S, 'opts', opts, 'levels', lv, 'err1', e1, 'errMax', em, ...
    'rate1', log(e1(1:end-1)./e1(2:end))/log(S.r), ...
    'rateMax', log(em(1:end-1)./em(2:end))/log(S.r), ...
    'matlab', version, 'date', string(datetime('now')));
fprintf('  1-norm  : %s\n', fmtRow(res.err1, res.rate1));
fprintf('  max-norm: %s\n', fmtRow(res.errMax, res.rateMax));
if ~isempty(opts.Save)
    root = fileparts(fileparts(mfilename('fullpath')));
    outDir = fullfile(root, 'results', 'raw');
    if ~isfolder(outDir), mkdir(outDir); end
    res.levels = rmfield(res.levels, {'cellVol', 'errVol', 'cellXY'});
    save(fullfile(outDir, [opts.Save '.mat']), '-struct', 'res');
end
end

function m = levelMesh(S, opts, k, N, h)
persistent coarse
if strcmp(opts.Mesh, 'cartesian')
    m = trimars.mesh.cartesian(S.domain, N);
elseif ~opts.Nested
    m = trimars.mesh.generate(S.domain, h, 'Jitter', opts.Jitter, 'Smooth', opts.Smooth, ...
        'Seed', opts.Seed + k - 1);
else
    if k == 1
        coarse = trimars.mesh.generate(S.domain, h, 'Jitter', opts.Jitter, ...
            'Smooth', opts.Smooth, 'Seed', opts.Seed);
        m = coarse;
        m.coarseCell = [];
    else
        [m, parent] = trimars.mesh.refine4(coarse);
        m.group = (1:size(m.T, 1))';                    % fine cells are triangles
        m.nCells = size(m.T, 1);
        m.coarseCell = parent;                          % previous level's cell
        coarse = m;
    end
end
end

function [e1, em] = exactNorms(lv)
n = numel(lv);
e1 = zeros(1, n); em = zeros(1, n);
for k = 1:n
    e = lv(k).errVol(lv(k).errVol > eps);
    if isempty(e), e = eps; end
    e1(k) = sum(e);
    em(k) = max(e)/lv(k).h;
end
end

function [e1, em] = richardson(lv, r)
% Errors between level k-1 and level k summed onto level k-1's cells.
n = numel(lv);
e1 = zeros(1, n-1); em = zeros(1, n-1);
for k = 2:n
    if isempty(lv(k).parentCell)                        % Cartesian: r-by-r blocks
        Nf = round(sqrt(numel(lv(k).cellVol)));
        F = reshape(lv(k).cellVol, Nf, Nf);             % (j, i) with md2id ordering
        C = zeros(Nf/r);
        for a = 1:r
            for b = 1:r
                C = C + F(a:r:end, b:r:end);
            end
        end
        coarsened = C(:);
    else
        coarsened = accumarray(lv(k).parentCell, lv(k).cellVol);
    end
    e = abs(lv(k-1).cellVol - coarsened);
    e = e(e > eps);
    if isempty(e), e = eps; end
    e1(k-1) = sum(e);
    em(k-1) = max(e);
end
end

function s = fmtRow(e, r)
s = sprintf('%.2e', e(1));
for k = 1:numel(r)
    s = [s, sprintf(' & %.2f & %.2e', r(k), e(k+1))]; %#ok<AGROW>
end
end

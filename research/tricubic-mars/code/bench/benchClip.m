function T = benchClip(Ns)
%BENCHCLIP Time volume-fraction computation: original cutCells+computeVofs vs
%   trimars.clip.cutMesh, on Cartesian grids N-by-N of [0,1]^2 for the disk
%   of test 1 with h_L = h^2 (8th-order marker spacing); cutMesh also on a
%   Delaunay mesh of the same h. Returns wall times and max per-cell
%   difference on the Cartesian grid.

if nargin < 1
    Ns = [64 128 256];
end
trimars.io.useOriginal('2020-02');
cleanup = onCleanup(@() trimars.io.useOriginal('off'));
shapes = struct('parent', 0, 'children', [], 'type', 'ellipse', ...
    'pars', [0.5 0.75 0.15 0.15], 'material', 1);
rows = cell(numel(Ns), 7);
for k = 1:numel(Ns)
    N = Ns(k); h = 1/N; hL = h^2;
    splines = initializeSplines([0 0], h, shapes, 4, hL);
    tic;
    [spg, tags] = cutCells([0 0], h, [N N], splines, 1, 1, []);
    vOrig = computeVofs(spg, tags, 1);
    tOrig = toc;
    brk = fnbrk(splines.xsp, 'breaks');
    c = trimars.track.makeCurve([fnval(splines.xsp, brk); fnval(splines.ysp, brk)], splines.pars);
    mC = trimars.mesh.cartesian([0 1; 0 1], N);
    tic;
    vof = trimars.clip.cutMesh(c, mC);
    vCell = accumarray(mC.group, vof.*mC.area)./mC.cellArea;
    tNewC = toc;
    mD = trimars.mesh.generate([0 1; 0 1], h);
    tic;
    trimars.clip.cutMesh(c, mD);
    tNewD = toc;
    rows(k,:) = {N, numel(brk) - 1, tOrig, tNewC, tNewD, tOrig/tNewC, max(abs(vCell - vOrig(:)))};
end
T = cell2table(rows, 'VariableNames', {'N', 'pieces', 'orig_s', 'newCart_s', ...
    'newDelaunay_s', 'speedup', 'maxCellDiff'});
end

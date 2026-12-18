function T = benchTrack(cases)
%BENCHTRACK Time the tracking loop: original (grid-coupled), original without
%   the grid step, and trimars.track.trackInterface.
%   T = benchTrack(cases) runs each [testId, gridLevel] row of cases (default
%   [1 2; 16 2; 22 1]) of testFactoryCubicMARS from t0 to te once per
%   implementation (wall time, tic/toc). Returns times in seconds, speedups,
%   and final marker counts.

if nargin < 1
    cases = [1 2; 16 2; 22 1];
end
trimars.io.useOriginal('2020-02');
fixtures = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'tests', 'fixtures');
addpath(fixtures);
cleanup = onCleanup(@() cleanupPaths(fixtures));

tests = testFactoryCubicMARS;
rows = cell(size(cases, 1), 9);
for r = 1:size(cases, 1)
    tid = cases(r, 1); k = cases(r, 2);
    S = tests(tid);
    h = S.h0 / S.r^(k-1);
    N = S.N0 * S.r^(k-1);
    dt = S.h0*S.Cr/S.uM / S.r^(k-1);
    lens = S.factorHL*[1/S.rangeFactor 1]*h^(S.orderOfSoln/S.orderOfSpline);
    splines = initializeSplines(S.llc0, h, S.shapesT0, S.orderOfSpline, mean(lens));
    orient = determineOrientationFromParentIDs(S.shapesT0, 1);
    vel = velocityFactory(S.vel, S.velPar);
    args = {S.llc0, h, N, S.t0, S.te, dt, vel, S.vel, splines, orient, lens, ...
        S.orderOfSoln, 0, 0, 'png', []};

    tic; evalc('sp1 = trackInterface(args{:});'); tOrig = toc;
    tic; evalc('sp2 = trackInterfaceNoGrid(args{:});'); tNoGrid = toc;
    curves = fromOriginal(splines);
    velNew = trimars.track.velocity(S.vel, S.velPar);
    tic;
    c3 = trimars.track.trackInterface(curves, S.t0, S.te, dt, velNew, lens, ...
        S.orderOfSoln, 'SplineOrder', S.orderOfSpline);
    tNew = toc;
    rows(r, :) = {tid, k, tOrig, tNoGrid, tNew, tOrig/tNew, tNoGrid/tNew, ...
        numel(fnbrk(sp2(1).xsp, 'breaks')), size(c3(1).pts, 2)};
    clear sp1
end
T = cell2table(rows, 'VariableNames', {'test', 'grid', 'orig_s', 'origNoGrid_s', ...
    'new_s', 'speedupVsOrig', 'speedupVsNoGrid', 'markersNoGrid', 'markersNew'});
end

function curves = fromOriginal(splines)
for s = numel(splines):-1:1
    brk = fnbrk(splines(s).xsp, 'breaks');
    pts = [fnval(splines(s).xsp, brk); fnval(splines(s).ysp, brk)];
    curves(s) = trimars.track.makeCurve(pts, splines(s).pars, splines(s).parent, ...
        splines(s).children, splines(s).material);
end
end

function cleanupPaths(fixtures)
rmpath(fixtures);
trimars.io.useOriginal('off');
end

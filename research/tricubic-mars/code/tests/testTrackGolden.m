function tests = testTrackGolden
%TESTTRACKGOLDEN Golden tests: trimars.track vs the original package (2020-02).
%   The full-loop tests compare against tests/fixtures/trackInterfaceNoGrid,
%   the original trackInterface with only the Eulerian grid step removed.
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
pkg = trimars.io.useOriginal('2020-02');
testCase.TestData.fixtures = fullfile(fileparts(mfilename('fullpath')), 'fixtures');
addpath(testCase.TestData.fixtures);
testCase.TestData.pkg = pkg;
rng(7);
end

function teardownOnce(testCase)
rmpath(testCase.TestData.fixtures);
trimars.io.useOriginal('off');
end

% --- kernels ---------------------------------------------------------------

function testVelocityFields(testCase)
p = rand(2, 1000);
for v = {{'vortex20', 2}, {'vortex80', 8}, {'deformation', 2}, {'rotationZalesak', [2 2 0.5]}}
    a = velocityFactory(v{1}{1}, v{1}{2});
    b = trimars.track.velocity(v{1}{1}, v{1}{2});
    verifyEqual(testCase, b(p, 0.3), a(p, 0.3), v{1}{1});
end
end

function testRungeKuttaAllOrders(testCase)
p0 = 0.2 + 0.6*rand(2, 500);
vel = trimars.track.velocity('deformation', 2);
for order = 2:8
    a = explicitRungeKutta(p0, 0.1, 0.1 + 1/64, vel, order);
    b = trimars.track.rk(p0, 0.1, 0.1 + 1/64, vel, order);
    verifyLessThanOrEqual(testCase, max(abs(a(:) - b(:))), 1e-15, sprintf('order %d', order));
end
end

function testSmallEdges(testCase)
for trial = 1:200
    n = randi([5 60]);
    len = 0.01 + 0.04*rand(1, n);
    len(rand(1, n) < 0.35) = 1e-4*rand;          % many short chords, incl. runs
    th = cumsum([0, len]); th = 2*pi*th/th(end);
    pts = [cos(th); sin(th)];
    pts(:, end) = pts(:, 1);
    mustStay = unique(randi(n + 1, 1, randi([0 3])));
    a = locateSmallEdges(pts, 1e-3, mustStay);
    b = trimars.track.smallEdges(pts, 1e-3, mustStay);
    verifyEqual(testCase, b(:)', a(:)', sprintf('trial %d', trial));
end
end

function testIncludeKinksAndNearest(testCase)
pts = rand(2, 30); pts(:, end) = pts(:, 1);
for kid = {[], 1, 7, [1 9 20], [4 12 25 30]}
    [p1, s1] = includeKinks(pts, kid{1}, 4);
    [p2, s2] = trimars.track.includeKinks(pts, kid{1}, 4);
    verifyEqual(testCase, p2, p1);
    verifyEqual(testCase, s2, s1);
end
kinks = pts(:, [3 17]) + 1e-9;
verifyEqual(testCase, trimars.track.nearestMarkers(kinks, pts), locateSubsetIndices(kinks, pts));
end

function testSplitLongEdges(testCase)
th = linspace(0, 2*pi, 41);
oldPts = [cos(th); sin(th)]; oldPts(:, end) = oldPts(:, 1);
newPts = oldPts .* (1 + 2*rand(1, 41)); newPts(:, end) = newPts(:, 1);
[xsp, ysp] = generateSplineBdry(oldPts, [4, 41]);
spln = struct('xsp', xsp, 'ysp', ysp, 'pars', [4, 41]);
[a, noChange] = splitLongEdges(newPts, spln, 0.2);
[t, cx, cy] = trimars.spline.fit(oldPts, [4, 41]);
[b, isNew] = trimars.track.splitLongEdges(newPts, oldPts, t, cx, cy, 0.2);
verifyFalse(testCase, noChange);
verifyEqual(testCase, size(b), size(a));
verifyLessThanOrEqual(testCase, max(abs(a(:) - b(:))), 1e-13);
verifyEqual(testCase, nnz(isNew), size(a, 2) - 41);
end

% --- full evolution vs the decoupled original ------------------------------

function testVortexFullRun(testCase)
% Test 1 of testFactoryCubicMARS on the coarsest grid: vortex T=2, 4th order.
compareEvolution(testCase, 1, 1, inf);
end

function testDeformation8thOrder(testCase)
% Test 16 (deformation, 8th order, h_L = h^2), 12 steps.
compareEvolution(testCase, 16, 1, 12);
end

function testZalesakKinks(testCase)
% Test 22 (slotted disk, kinks), 15 steps.
compareEvolution(testCase, 22, 1, 15);
end

function compareEvolution(testCase, tid, k, nSteps)
tests = testFactoryCubicMARS;
T = tests(tid);
h = T.h0 / T.r^(k-1);
N = T.N0 * T.r^(k-1);
dt = T.h0*T.Cr/T.uM / T.r^(k-1);
te = min(T.te, T.t0 + nSteps*dt);
rng_ = T.factorHL*[1/T.rangeFactor 1]*h^(T.orderOfSoln/T.orderOfSpline);
splines = initializeSplines(T.llc0, h, T.shapesT0, T.orderOfSpline, mean(rng_));
orient = determineOrientationFromParentIDs(T.shapesT0, 1);
vel = velocityFactory(T.vel, T.velPar);

curves = fromOriginal(splines);
[~, ref] = evalc(['trackInterfaceNoGrid(T.llc0, h, N, T.t0, te, dt, vel, T.vel, splines, ' ...
    'orient, rng_, T.orderOfSoln, 0, 0, ''png'', [])']);
new = trimars.track.trackInterface(curves, T.t0, te, dt, ...
    trimars.track.velocity(T.vel, T.velPar), rng_, T.orderOfSoln, 'SplineOrder', T.orderOfSpline);

for s = 1:numel(ref)
    brk = fnbrk(ref(s).xsp, 'breaks');
    pRef = [fnval(ref(s).xsp, brk); fnval(ref(s).ysp, brk)];
    verifyEqual(testCase, size(new(s).pts), size(pRef), 'marker count');
    if isequal(size(new(s).pts), size(pRef))
        verifyLessThanOrEqual(testCase, max(abs(new(s).pts(:) - pRef(:))), 1e-11, 'markers');
        verifyEqual(testCase, new(s).pars, ref(s).pars, 'pars');
    end
end
end

function curves = fromOriginal(splines)
for s = numel(splines):-1:1
    brk = fnbrk(splines(s).xsp, 'breaks');
    pts = [fnval(splines(s).xsp, brk); fnval(splines(s).ysp, brk)];
    curves(s) = trimars.track.makeCurve(pts, splines(s).pars, splines(s).parent, ...
        splines(s).children, splines(s).material);
end
end

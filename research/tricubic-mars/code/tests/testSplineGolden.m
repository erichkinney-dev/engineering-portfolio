function tests = testSplineGolden
%TESTSPLINEGOLDEN Golden tests: trimars.spline.fit/evaluate vs original generateSplineBdry/fnval.
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
testCase.TestData.tol = 1e-12;
trimars.io.useOriginal('2020-02');
rng(20261029);
end

function teardownOnce(~)
trimars.io.useOriginal('off');
end

function testPeriodicCircleNonuniform(testCase)
th = sort([0, 2*pi*rand(1, 48), 2*pi]);
pts = [0.5 + 0.15*cos(th); 0.75 + 0.15*sin(th)];
pts(:, end) = pts(:, 1);
compareFits(testCase, pts, [4, size(pts, 2)]);
end

function testPeriodicJitteredEllipse(testCase)
n = 500;
th = linspace(0, 2*pi, n + 1) + 0.3*(2*pi/n)*[0, rand(1, n-1) - 0.5, 0];
pts = [2 + 0.5*cos(th) + 1e-3*randn(1, n+1); 2.75 + 0.3*sin(th)];
pts(:, end) = pts(:, 1);
compareFits(testCase, pts, [4, n + 1]);
end

function testSingleKinkNotAKnot(testCase)
% Teardrop: smooth except at pts(:,1), the [4, 1] case.
th = linspace(0, 2*pi, 61);
pts = [sin(th/2).^3 .* cos(th); sin(th/2).^3 .* sin(th) + 0.1*sin(th)];
pts(:, end) = pts(:, 1);
compareFits(testCase, pts, [4, 1]);
end

function testMultiBlockMixed(testCase)
% Slotted-disk-like curve: a cubic arc, a 3-marker block (linear), a linear
% block, and a cubic block, separated by kinks.
arc = [cos(linspace(0.2, 2*pi - 0.2, 40)); sin(linspace(0.2, 2*pi - 0.2, 40))];
seg1 = [linspace(arc(1,end), 0.3, 3); linspace(arc(2,end), -0.2, 3)];
seg2 = [linspace(0.3, 0.3, 6); linspace(-0.2, 0.2, 6)];
bump = [0.3 + 0.1*sin(linspace(0, pi, 12)); linspace(0.2, arc(2,1), 12)];
bump(:, end) = arc(:, 1);
pts = [arc, seg1(:, 2:end), seg2(:, 2:end), bump(:, 2:end)];
e1 = 40; e2 = e1 + 2; e3 = e2 + 5; e4 = e3 + 11;
compareFits(testCase, pts, [4, e1; 4, e2; 2, e3; 4, e4]);
end

function testLinearSingleBlock(testCase)
th = linspace(0, 2*pi, 33);
pts = [cos(th); 0.5*sin(th)];
pts(:, end) = pts(:, 1);
compareFits(testCase, pts, [2, 33]);
end

function testFewPiecePeriodic(testCase)
% Smallest closed curves: three pieces, and the degenerate two-piece case.
compareFits(testCase, [0 1 0.2 0; 0 0.5 1 0], [4, 4]);
compareFits(testCase, [0 1 0; 0 0.5 0], [4, 3]);
end

% --- helpers ---------------------------------------------------------------

function compareFits(testCase, pts, pars)
[xsp, ysp] = generateSplineBdry(pts, pars);
[t, cx, cy] = trimars.spline.fit(pts, pars);
tOrig = fnbrk(xsp, 'breaks');
scale = max(1, max(abs(pts(:))));
L = t(end);

verifyLessThanOrEqual(testCase, max(abs(t - tOrig)) / L, testCase.TestData.tol, 'breaks');

tq = [t, L*rand(1, 2000)];
pNew = trimars.spline.evaluate(t, cx, cy, tq);
pOld = [fnval(xsp, tq); fnval(ysp, tq)];
verifyLessThanOrEqual(testCase, max(abs(pNew(:) - pOld(:))) / scale, ...
    testCase.TestData.tol, 'positions');

% First derivatives (relative to their own size).
piece = discretize(tq, t);
s = tq - t(piece);
dNew = [(3*cx(piece,1)'.*s + 2*cx(piece,2)').*s + cx(piece,3)'; ...
        (3*cy(piece,1)'.*s + 2*cy(piece,2)').*s + cy(piece,3)'];
dOld = [fnval(fnder(xsp), tq); fnval(fnder(ysp), tq)];
verifyLessThanOrEqual(testCase, max(abs(dNew(:) - dOld(:))) / max(1, max(abs(dOld(:)))), ...
    1e3*testCase.TestData.tol, 'derivatives');
end

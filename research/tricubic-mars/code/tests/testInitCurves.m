function tests = testInitCurves
%TESTINITCURVES Unit tests for trimars.track.initCurves.
tests = functiontests(localfunctions);
end

function testDiskClosedAndAccurate(testCase)
shape = struct('parent', 0, 'children', [], 'type', 'ellipse', ...
    'pars', [0.5 0.75 0.15 0.15], 'material', 1);
L = 1/256;
c = trimars.track.initCurves(shape, 4, L);
verifyEqual(testCase, c.pts(:, end), c.pts(:, 1));
verifyEqual(testCase, c.pars, [4, size(c.pts, 2)]);
d = diff(c.pts, 1, 2);
verifyLessThanOrEqual(testCase, max(sqrt(sum(d.^2))), L);
% counter-clockwise, area within the cubic-spline error O(L^4)
verifyLessThan(testCase, abs(trimars.spline.area(c.t, c.cx, c.cy) - pi*0.15^2), 10*L^4);
end

function testSlottedDiskStructure(testCase)
shape = struct('parent', 0, 'children', [], 'type', 'slottedDisk', ...
    'pars', [2 2.75 0.5 0.4 0.06], 'material', 1);
L = 0.01;
c = trimars.track.initCurves(shape, 4, L);
verifyEqual(testCase, c.pts(:, end), c.pts(:, 1));
verifyEqual(testCase, size(c.pars), [4 2]);
verifyEqual(testCase, c.pars(:, 1)', [4 2 2 2]);
verifyEqual(testCase, c.pars(end, 2), size(c.pts, 2));
k = trimars.track.kinks(c);
verifyEqual(testCase, size(k, 2), 4);
% exact area: disk minus slot, minus the circular cap below the slot
R = 0.5; s = 0.06; da = asin(s/R/2);
slotTop = 2.75 + R - 0.4; arcY = 2.75 - R*cos(da);
capArea = R^2*(2*da - sin(2*da))/2;      % circular segment cut off by the chord
exact = pi*R^2 - capArea - s*(slotTop - arcY);
verifyLessThan(testCase, abs(trimars.spline.area(c.t, c.cx, c.cy) - exact), 1e-6);
end

function testHoleIsClockwise(testCase)
shapes = struct('parent', {0, 1}, 'children', {2, []}, 'type', {'ellipse', 'ellipse'}, ...
    'pars', {[0.5 0.5 0.3 0.3], [0.5 0.5 0.1 0.1]}, 'material', {1, 1});
c = trimars.track.initCurves(shapes, 4, 0.01);
verifyGreaterThan(testCase, trimars.spline.area(c(1).t, c(1).cx, c(1).cy), 0);
verifyLessThan(testCase, trimars.spline.area(c(2).t, c(2).cx, c(2).cy), 0);
end

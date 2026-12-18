function tests = testClip
%TESTCLIP Tests of trimars.clip.cutMesh and the exact references.
tests = functiontests(localfunctions);
end

function testDiskConservationAndExact(testCase)
m = trimars.mesh.generate([0 1; 0 1], 1/32);
shape = disk(0.5, 0.75, 0.15);
c = trimars.track.initCurves(shape, 4, 1/1024);
[vof, out] = trimars.clip.cutMesh(c, m);
checkClean(testCase, out);
Aspl = trimars.spline.area(c.t, c.cx, c.cy);
verifyEqual(testCase, sum(vof.*m.area), Aspl, 'RelTol', 1e-13);
ex = trimars.ref.exactVofs(shape, m);
verifyEqual(testCase, sum(ex.*m.area), pi*0.15^2, 'RelTol', 1e-14);
verifyLessThan(testCase, sum(abs(vof - ex).*m.area), 1e-11);   % spline vs circle
end

function testCartesianMatchesOriginalCutCells(testCase)
trimars.io.useOriginal('2020-02');
cleanup = onCleanup(@() trimars.io.useOriginal('off'));
N = 32; h = 1/N;
shapes = disk(0.5, 0.75, 0.15);
splines = initializeSplines([0 0], h, shapes, 4, 0.1*h);
[spg, tags] = cutCells([0 0], h, [N N], splines, 1, 1, []);
vOrig = computeVofs(spg, tags, 1);
brk = fnbrk(splines.xsp, 'breaks');
c = trimars.track.makeCurve([fnval(splines.xsp, brk); fnval(splines.ysp, brk)], splines.pars);
m = trimars.mesh.cartesian([0 1; 0 1], N);
[vof, out] = trimars.clip.cutMesh(c, m);
checkClean(testCase, out);
vCell = accumarray(m.group, vof.*m.area)./m.cellArea;
verifyLessThan(testCase, max(abs(vCell - vOrig(:))), 1e-12);
end

function testCurveThroughMeshVertices(testCase)
% circle centred on a grid vertex with radius 4h passes through vertices
m = trimars.mesh.cartesian([0 1; 0 1], 16);
shape = disk(0.5, 0.5, 0.25);
c = trimars.track.initCurves(shape, 4, 0.25*2*pi/256);   % 256 markers, incl. the 4 axis points
[vof, out] = trimars.clip.cutMesh(c, m);
checkClean(testCase, out);
verifyGreaterThan(testCase, out.nVertexCrossings, 3);
verifyEqual(testCase, sum(vof.*m.area), trimars.spline.area(c.t, c.cx, c.cy), 'RelTol', 1e-13);
ex = trimars.ref.exactVofs(shape, m);
verifyLessThan(testCase, max(abs(vof - ex)), 1e-7);
end

function testAnnulusHole(testCase)
m = trimars.mesh.generate([0 1; 0 1], 1/24, 'Seed', 2);
shapes = struct('parent', {0, 1}, 'children', {2, []}, 'type', {'ellipse', 'ellipse'}, ...
    'pars', {[0.5 0.5 0.3 0.3], [0.52 0.49 0.12 0.12]}, 'material', {1, 1});
c = trimars.track.initCurves(shapes, 4, 1/512);
[vof, out] = trimars.clip.cutMesh(c, m);
checkClean(testCase, out);
verifyEqual(testCase, sum(vof.*m.area), pi*(0.3^2 - 0.12^2), 'RelTol', 1e-9);
verifyGreaterThanOrEqual(testCase, out.vofMin, -1e-12);
verifyLessThanOrEqual(testCase, out.vofMax, 1 + 1e-12);
end

function testTinyCurveInsideOneTriangle(testCase)
m = trimars.mesh.generate([0 1; 0 1], 1/8);
ctr = mean(m.P(m.T(17,:), :), 1);
shape = disk(ctr(1), ctr(2), 1e-3);
c = trimars.track.initCurves(shape, 4, 1e-4);
[vof, out] = trimars.clip.cutMesh(c, m);
checkClean(testCase, out);
Aspl = trimars.spline.area(c.t, c.cx, c.cy);
verifyEqual(testCase, vof(17), Aspl/m.area(17), 'RelTol', 1e-12);
verifyEqual(testCase, nnz(vof), 1);
end

function testSlottedDiskRandomMotions(testCase)
m = trimars.mesh.generate([0 4; 0 4], 1/16, 'Seed', 4);
rng(3);
for trial = 1:20
    shift = 0.5*(rand(1, 2) - 0.5);
    shape = struct('parent', 0, 'children', [], 'type', 'slottedDisk', ...
        'pars', [2 + shift(1), 2.75 + shift(2), 0.5 0.4 0.06], 'material', 1);
    c = trimars.track.initCurves(shape, 4, 1/400);
    [vof, out] = trimars.clip.cutMesh(c, m);
    checkClean(testCase, out);
    verifyEqual(testCase, sum(vof.*m.area), trimars.spline.area(c.t, c.cx, c.cy), 'RelTol', 1e-12);
    ex = trimars.ref.exactVofs(shape, m);
    verifyLessThan(testCase, sum(abs(vof - ex).*m.area), 1e-9, sprintf('trial %d', trial));
end
end

% --- helpers ---------------------------------------------------------------

function s = disk(cx, cy, R)
s = struct('parent', 0, 'children', [], 'type', 'ellipse', 'pars', [cx cy R R], 'material', 1);
end

function checkClean(testCase, out)
verifyEqual(testCase, out.segmentConflicts, 0, 'segment conflicts');
verifyEqual(testCase, out.alternationViolations, 0, 'alternation violations');
verifyEqual(testCase, out.statusConflicts, 0, 'status conflicts');
verifyGreaterThanOrEqual(testCase, out.vofMin, -1e-10, 'vof below 0');
verifyLessThanOrEqual(testCase, out.vofMax, 1 + 1e-10, 'vof above 1');
end

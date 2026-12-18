function tests = testFactoryTriMARS
%TESTFACTORYTRIMARS The SISC 2018 cubic MARS benchmarks, as data.
%   tests = testFactoryTriMARS returns a struct array of the 15 cubic-spline
%   benchmarks (vortex T=2, vortex T=8, vortex to T/2 with Richardson
%   extrapolation, deformation, Zalesak rotation; orders 4, 6, 8) with the
%   parameters of testFactoryCubicMARS in package 2020-02; origId is the test
%   number there. Fields:
%     name, origId, vel, velPar, shapesT0, shapesTe (exact shape at te; empty
%     for Richardson tests), t0, te, uM, Cr, domain, N0 (cells per side of
%     the coarsest grid), r, nGrids, orderOfSpline, orderOfSoln, factorHL,
%     rangeFactor (1/r_tiny), errEval ('exact' or 'richardson').
%   The grid size of level k is h = (domain width)/N0/r^(k-1); the marker
%   spacing range is factorHL*[1/rangeFactor 1]*h^(orderOfSoln/orderOfSpline).
%
%   E4 adds complex shapes (vortex flow with period T = 8, exact solution =
%   initial shape at te = T), with ids outside the original numbering:
%     101-103  bird (testFactoryCubicMARSbird: 13 nested curves of arcs and
%              segments; N0, nGrids and factorHL as its first three tests)
%     111-113  panda (testFactoryCubicMARSpanda data, as smooth cubic curves)
%   Their shapes come from experiments/shapes/*.mat (makeShapeData).

disk = @(cx, cy) struct('parent', 0, 'children', [], 'type', 'ellipse', ...
    'pars', [cx cy 0.15 0.15], 'material', 1);
zal = struct('parent', 0, 'children', [], 'type', 'slottedDisk', ...
    'pars', [2 2.75 0.5 0.4 0.06], 'material', 1);
unit = [0 1; 0 1];
shapeDir = fullfile(fileparts(mfilename('fullpath')), 'shapes');
bird = getfield(load(fullfile(shapeDir, 'bird.mat')), 'shapes'); %#ok<GFLD>
panda = getfield(load(fullfile(shapeDir, 'panda.mat')), 'shapes'); %#ok<GFLD>
base = struct('name', '', 'origId', 0, 'vel', '', 'velPar', [], 'shapesT0', [], ...
    'shapesTe', [], 't0', 0, 'te', 0, 'uM', 1, 'Cr', 1, 'domain', unit, 'N0', 16, ...
    'r', 2, 'nGrids', 3, 'orderOfSpline', 4, 'orderOfSoln', 4, 'factorHL', 0.1, ...
    'rangeFactor', 100, 'errEval', 'exact');

% name, origId, vel, velPar, shape, te, domain, N0, nGrids, order, factorHL, errEval
rows = {
    'vortexT2',       1, 'vortex20',        2,          disk(0.5, 0.75), 2,    unit,       16, 3, 4, 0.1, 'exact'
    'vortexT2',       2, 'vortex20',        2,          disk(0.5, 0.75), 2,    unit,       16, 3, 6, 1.0, 'exact'
    'vortexT2',       3, 'vortex20',        2,          disk(0.5, 0.75), 2,    unit,       16, 3, 8, 1.0, 'exact'
    'vortexT8',       5, 'vortex80',        8,          disk(0.5, 0.75), 8,    unit,       32, 3, 4, 0.2, 'exact'
    'vortexT8',       6, 'vortex80',        8,          disk(0.5, 0.75), 8,    unit,       32, 3, 6, 0.5, 'exact'
    'vortexT8',       7, 'vortex80',        8,          disk(0.5, 0.75), 8,    unit,       32, 3, 8, 2.0, 'exact'
    'vortexT8half',  11, 'vortex80',        8,          disk(0.5, 0.75), 4,    unit,       32, 4, 4, 0.2, 'richardson'
    'vortexT8half',  12, 'vortex80',        8,          disk(0.5, 0.75), 4,    unit,       32, 4, 6, 0.5, 'richardson'
    'vortexT8half',  13, 'vortex80',        8,          disk(0.5, 0.75), 4,    unit,       32, 4, 8, 2.0, 'richardson'
    'deformation',   14, 'deformation',     2,          disk(0.5, 0.5),  2,    unit,       16, 4, 4, 0.1, 'exact'
    'deformation',   15, 'deformation',     2,          disk(0.5, 0.5),  2,    unit,       16, 4, 6, 1.0, 'exact'
    'deformation',   16, 'deformation',     2,          disk(0.5, 0.5),  2,    unit,       16, 4, 8, 1.0, 'exact'
    'zalesak',       22, 'rotationZalesak', [2 2 0.5],  zal,             4*pi, [0 4; 0 4], 64, 3, 4, 0.2, 'exact'
    'zalesak',       23, 'rotationZalesak', [2 2 0.5],  zal,             4*pi, [0 4; 0 4], 64, 3, 6, 1.0, 'exact'
    'zalesak',       24, 'rotationZalesak', [2 2 0.5],  zal,             4*pi, [0 4; 0 4], 64, 3, 8, 1.0, 'exact'
    'bird',         101, 'vortex80',        8,          bird,            8,    unit,       16, 3, 4, 0.1, 'exact'
    'bird',         102, 'vortex80',        8,          bird,            8,    unit,       16, 3, 6, 0.7, 'exact'
    'bird',         103, 'vortex80',        8,          bird,            8,    unit,       16, 3, 8, 4.0, 'exact'
    'panda',        111, 'vortex80',        8,          panda,           8,    unit,       32, 3, 4, 0.2, 'exact'
    'panda',        112, 'vortex80',        8,          panda,           8,    unit,       32, 3, 6, 0.5, 'exact'
    'panda',        113, 'vortex80',        8,          panda,           8,    unit,       32, 3, 8, 2.0, 'exact'
    };
tests = repmat(base, size(rows, 1), 1);
for i = 1:size(rows, 1)
    [tests(i).name, tests(i).origId, tests(i).vel, tests(i).velPar, tests(i).shapesT0, ...
        tests(i).te, tests(i).domain, tests(i).N0, tests(i).nGrids, tests(i).orderOfSoln, ...
        tests(i).factorHL, tests(i).errEval] = rows{i, :};
    if strcmp(tests(i).errEval, 'exact')
        tests(i).shapesTe = tests(i).shapesT0;     % periodic flows return to the start
    end
end
end

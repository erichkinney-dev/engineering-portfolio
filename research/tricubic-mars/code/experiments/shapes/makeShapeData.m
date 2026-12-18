function makeShapeData()
%MAKESHAPEDATA Build the bird and panda shape data used by E4 (run once).
%   Writes experiments/shapes/bird.mat and panda.mat, each a struct array
%   `shapes` of type 'markers' (fields type, pts, pars, parent, children,
%   material) for trimars.track.initCurves and trimars.ref.exactVofs.
%     bird:  the 13 curves of testFactoryCubicMARSbird (package 2020-02), built
%            by the original initializeSplines with markers no further apart
%            than 2e-4, keeping its blocks and kinks (ellipse arcs, segments).
%     panda: the 10 curves of testFactoryCubicMARSpanda: the data points in
%            pandanew/panda<k>.txt scaled by 0.1 and shifted by 0.25 (as the
%            original), each defined as a periodic cubic spline through them
%            (the original used a polygon).

here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));
pkg = trimars.io.useOriginal('2020-02');
cleanup = onCleanup(@() trimars.io.useOriginal('off'));
itDir = fullfile(pkg, 'interfaceTracking');
oldDir = cd(itDir);
back = onCleanup(@() cd(oldDir));

% bird
tests = testFactoryCubicMARSbird;
T = tests(1);
sp = initializeSplines(T.llc0, 1/256, T.shapesT0, 4, 2e-4);
shapes = struct('type', {}, 'pts', {}, 'pars', {}, 'parent', {}, 'children', {}, 'material', {});
for s = 1:numel(sp)
    brk = fnbrk(sp(s).xsp, 'breaks');
    p = [fnval(sp(s).xsp, brk); fnval(sp(s).ysp, brk)];
    p(:, end) = p(:, 1);
    shapes(s) = struct('type', 'markers', 'pts', p, 'pars', sp(s).pars, ...
        'parent', sp(s).parent, 'children', sp(s).children, 'material', sp(s).material);
end
save(fullfile(here, 'bird.mat'), 'shapes');
fprintf('bird: %d curves, %d markers\n', numel(shapes), sum(arrayfun(@(c) size(c.pts, 2), shapes)));

% panda
tests = testFactoryCubicMARSpanda;
T = tests(1);
shapes = struct('type', {}, 'pts', {}, 'pars', {}, 'parent', {}, 'children', {}, 'material', {});
for s = 1:numel(T.shapesT0)
    p = T.shapesT0(s).knots;               % already scaled by the factory
    p(:, end) = p(:, 1);
    shapes(s) = struct('type', 'markers', 'pts', p, 'pars', [4, size(p, 2)], ...
        'parent', T.shapesT0(s).parent, 'children', T.shapesT0(s).children, ...
        'material', T.shapesT0(s).material);
end
save(fullfile(here, 'panda.mat'), 'shapes');
fprintf('panda: %d curves, %d markers\n', numel(shapes), sum(arrayfun(@(c) size(c.pts, 2), shapes)));
end

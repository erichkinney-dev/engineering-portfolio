function T = benchSpline(ns)
%BENCHSPLINE Time spline fit and evaluation: trimars.spline vs the original package.
%   T = benchSpline(ns) fits a periodic cubic through n markers of a perturbed
%   circle and evaluates it at 4n parameters, for each n in ns (default
%   [1e3 1e4 1e5]), using timeit. Returns times in milliseconds and speedups.

if nargin < 1
    ns = [1e3 1e4 1e5];
end
trimars.io.useOriginal('2020-02');
cleanup = onCleanup(@() trimars.io.useOriginal('off'));
rng(1);

rows = cell(numel(ns), 7);
for k = 1:numel(ns)
    n = ns(k);
    th = linspace(0, 2*pi, n + 1);
    pts = [cos(th) + 1e-3*randn(1, n+1); sin(th)];
    pts(:, end) = pts(:, 1);
    pars = [4, n + 1];
    [t, cx, cy] = trimars.spline.fit(pts, pars);
    [xsp, ysp] = generateSplineBdry(pts, pars);
    tq = t(end) * rand(1, 4*n);

    fitOld = timeit(@() generateSplineBdry(pts, pars), 2);
    fitNew = timeit(@() trimars.spline.fit(pts, pars), 3);
    evOld = timeit(@() [fnval(xsp, tq); fnval(ysp, tq)]);
    evNew = timeit(@() trimars.spline.evaluate(t, cx, cy, tq));
    rows(k, :) = {n, 1e3*fitOld, 1e3*fitNew, fitOld/fitNew, 1e3*evOld, 1e3*evNew, evOld/evNew};
end
T = cell2table(rows, 'VariableNames', ...
    {'n', 'fitOrig_ms', 'fitNew_ms', 'fitSpeedup', 'evalOrig_ms', 'evalNew_ms', 'evalSpeedup'});
end

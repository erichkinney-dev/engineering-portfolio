function info = benchmarkFigures(h)
%BENCHMARKFIGURES Figures of the SISC 2018 benchmarks on Delaunay meshes.
%   info = benchmarkFigures(h) writes to results/figures/ (h defaults to 1/32,
%   the grid of Figs. 5.2 and 5.5 of Zhang 2018):
%     setup.{png,pdf}         initial shapes and streamlines of the three flows
%                             (cf. Figs. 5.1, 5.4)
%     vortex_snapshots.*      vortex shear, T = 8, h_L = 2h^2 (test 7), at
%                             t = 0, T/8, T/4, T/2, 3T/4, T (cf. Fig. 5.2)
%     deformation_snapshots.* deformation, h_L = h^2 (test 16), t = kT/8 (cf. Fig. 5.5)
%     markers.*               n(t)/n(t0), L(t)/L(t0) and 1/r_mks(t) for both
%                             (cf. Figs. 5.3, 5.6)
%   Snapshots fill the tracked region exactly inside the spline boundary and
%   draw the Delaunay mesh of size h on top; volume fractions on that mesh
%   give the final error.
%   Returns marker counts and final errors for the captions.

if nargin < 1
    h = 1/32;
end
root = fileparts(fileparts(mfilename('fullpath')));
outDir = fullfile(root, 'results', 'figures');
pal = palette();
tests = testFactoryTriMARS;

setupFigure(fullfile(outDir, 'setup'), tests, pal);

cases = {7, (0:8)*8/8, [0 1/8 1/4 1/2 3/4 1], 'vortex_snapshots', 2, 3; ...
         16, [], (0:8)/8, 'deformation_snapshots', 3, 3};
info = struct();
hist = cell(1, 2);
for q = 1:2
    S = tests([tests.origId] == cases{q, 1});
    frac = cases{q, 3};
    [frames, hist{q}, err] = track(S, h, frac*S.te);
    snapshotFigure(fullfile(outDir, cases{q, 4}), frames, frac, cases{q, 5}, cases{q, 6}, pal);
    n = hist{q}(:, 3);
    info.(S.name) = struct('nMarkersStartHalfEnd', [n(1), n(round(end/2)), n(end)], ...
        'nMarkersMax', max(n), 'E1final', err);
end
markersFigure(fullfile(outDir, 'markers'), hist, {'vortex shear, T = 8', 'deformation, T = 2'}, pal);
disp(info.vortexT8); disp(info.deformation);
end

% -------------------------------------------------------------------------

function [frames, hist, err] = track(S, h, times)
% Track the test at grid size h; return curves and volume fractions at the
% given times, the step history [t, length, chords], and the final E1 error.
lens = S.factorHL*[1/S.rangeFactor 1]*h^(S.orderOfSoln/S.orderOfSpline);
m = trimars.mesh.generate(S.domain, h, 'Seed', 1);
vel = trimars.track.velocity(S.vel, S.velPar);
c = trimars.track.initCurves(S.shapesT0, S.orderOfSpline, mean(lens));
frames = struct('t', {}, 'c', {}, 'vof', {}, 'm', {});
hist = zeros(0, 3);
tPrev = 0;
for j = 1:numel(times)
    if times(j) > tPrev
        [c, hj] = trimars.track.trackInterface(c, tPrev, times(j), S.Cr*h/S.uM, vel, lens, ...
            S.orderOfSoln, 'SplineOrder', S.orderOfSpline);
        hist = [hist; hj(2:end, :)]; %#ok<AGROW>
    elseif isempty(hist)
        d = diff(c(1).pts, 1, 2);
        hist = [0, sum(sqrt(sum(d.^2))), size(d, 2)];
    end
    tPrev = times(j);
    frames(j) = struct('t', times(j), 'c', c, 'vof', trimars.clip.cutMesh(c, m), 'm', m);
end
ex = trimars.ref.exactVofs(S.shapesTe, m);
e = abs(frames(end).vof - ex).*m.area;
err = sum(e(e > eps));
end

function snapshotFigure(file, frames, frac, nr, nc, pal)
w = 7.0; hgt = 2.45*nr;
fig = figure('Units', 'inches', 'Position', [0 0 w hgt], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, nr, nc, 'TileSpacing', 'compact', 'Padding', 'compact');
for j = 1:numel(frames)
    ax = nexttile(tl);
    f = frames(j);
    P = [];
    for cc = f.c(:)'
        P = [P, trimars.spline.evaluate(cc.t, cc.cx, cc.cy, ...
            linspace(0, cc.t(end), 20*size(cc.pts, 2)))]; %#ok<AGROW>
    end
    lo = min(P, [], 2)'; hi = max(P, [], 2)';
    pad = 0.06*max(hi - lo) + 0.01;
    box = [lo - pad; hi + pad];
    inView = any(f.m.P(f.m.T(:), 1) >= box(1,1) & f.m.P(f.m.T(:), 1) <= box(2,1) & ...
                 f.m.P(f.m.T(:), 2) >= box(1,2) & f.m.P(f.m.T(:), 2) <= box(2,2), 2);
    inView = any(reshape(inView, [], 3), 2);
    B = drawRegion(ax, f.c, pal.fluid);
    patch(ax, 'Faces', f.m.T(inView,:), 'Vertices', f.m.P, 'FaceColor', 'none', ...
        'EdgeColor', pal.mesh, 'EdgeAlpha', 0.8, 'LineWidth', 0.25);
    for k = 1:numel(B)
        plot(ax, B{k}(1,:), B{k}(2,:), 'Color', pal.ink, 'LineWidth', 0.6);
    end
    axis(ax, 'equal');
    xlim(ax, box(:,1)'); ylim(ax, box(:,2)');
    set(ax, 'FontSize', 7, 'XColor', pal.ink2, 'YColor', pal.ink2, 'Box', 'on', 'TickDir', 'out');
    title(ax, sprintf('(%c) t = %s', 'a' + j - 1, fracLabel(frac(j))), 'FontSize', 8, ...
        'FontWeight', 'normal', 'Color', pal.ink);
end
exportgraphics(fig, [file '.png'], 'Resolution', 300);
exportgraphics(fig, [file '.pdf'], 'ContentType', 'image', 'Resolution', 300);
close(fig);
end

function s = fracLabel(f)
[n, d] = rat(f);
if n == 0, s = '0';
elseif d == 1, s = 'T';
elseif n == 1, s = sprintf('T/%d', d);
else, s = sprintf('%dT/%d', n, d);
end
end

function markersFigure(file, hist, names, pal)
fig = figure('Units', 'inches', 'Position', [0 0 7.0 2.5], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for q = 1:2
    H = hist{q};
    t = H(:,1)/H(end,1);
    nr = H(:,3)/H(1,3);
    Lr = H(:,2)/H(1,2);
    inv = nr./Lr;                                 % markers per unit length, relative
    ax = nexttile(tl); hold(ax, 'on');
    k = 1:max(1, round(numel(t)/120)):numel(t);    % thin the dots
    h1 = plot(ax, t(k), nr(k), 'o', 'MarkerSize', 3, 'MarkerFaceColor', pal.series(1,:), ...
        'MarkerEdgeColor', 'none');
    h2 = plot(ax, t, Lr, '--', 'Color', pal.series(2,:), 'LineWidth', 1.5);
    h3 = plot(ax, t, inv, '-', 'Color', pal.series(3,:), 'LineWidth', 1.5);
    set(ax, 'FontSize', 8, 'XColor', pal.ink2, 'YColor', pal.ink2, 'GridColor', pal.grid, ...
        'GridAlpha', 1, 'Box', 'off', 'TickDir', 'out');
    grid(ax, 'on');
    xlabel(ax, '(t - t_0)/T', 'Color', pal.ink2);
    if q == 1, ylabel(ax, 'ratio to t_0', 'Color', pal.ink2); end
    title(ax, names{q}, 'FontSize', 9, 'FontWeight', 'normal', 'Color', pal.ink);
end
lgd = legend(ax, [h1 h2 h3], {'n_{mks}(t)/n_{mks}(t_0)', 'L(t)/L(t_0)', '1/r_{mks}(t)'}, ...
    'Orientation', 'horizontal', 'FontSize', 8, 'TextColor', pal.ink2, 'Box', 'off');
lgd.Layout.Tile = 'north';
exportgraphics(fig, [file '.png'], 'Resolution', 300);
exportgraphics(fig, [file '.pdf'], 'ContentType', 'vector');
close(fig);
end

function setupFigure(file, tests, pal)
fig = figure('Units', 'inches', 'Position', [0 0 7.0 2.4], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
ids = [1 14 22];
names = {'vortex shear', 'deformation', 'Zalesak disk'};
for q = 1:3
    S = tests([tests.origId] == ids(q));
    ax = nexttile(tl); hold(ax, 'on');
    [X, Y] = meshgrid(linspace(S.domain(1,1), S.domain(1,2), 201), ...
                      linspace(S.domain(2,1), S.domain(2,2), 201));
    switch q
        case 1, psi = sin(pi*X).^2.*sin(pi*Y).^2/pi;
        case 2, psi = sin(4*pi*(X+0.5)).*cos(4*pi*(Y+0.5))/(4*pi);
        case 3, psi = ((X-2).^2 + (Y-2).^2)/4;
    end
    contour(ax, X, Y, psi, 14, 'LineColor', pal.edge, 'LineWidth', 0.5);
    c = trimars.track.initCurves(S.shapesT0, 4, 0.002);
    for cc = c(:)'
        p = trimars.spline.evaluate(cc.t, cc.cx, cc.cy, linspace(0, cc.t(end), 2000));
        fill(ax, p(1,:), p(2,:), pal.ramp(8,:), 'EdgeColor', pal.ink, 'LineWidth', 0.8, ...
            'FaceAlpha', 0.85);
    end
    axis(ax, 'equal'); xlim(ax, S.domain(1,:)); ylim(ax, S.domain(2,:));
    set(ax, 'FontSize', 7, 'XColor', pal.ink2, 'YColor', pal.ink2, 'Box', 'on', 'TickDir', 'out');
    title(ax, names{q}, 'FontSize', 9, 'FontWeight', 'normal', 'Color', pal.ink);
end
exportgraphics(fig, [file '.png'], 'Resolution', 300);
exportgraphics(fig, [file '.pdf'], 'ContentType', 'vector');
close(fig);
end

function pal = palette()
% dataviz reference palette, light mode
hx = @(s) sscanf(s(2:end), '%2x%2x%2x')'/255;
pal.ink = hx('#0b0b0b'); pal.ink2 = hx('#52514e'); pal.grid = hx('#e4e3df');
pal.edge = hx('#c9c8c2');
pal.mesh = hx('#a8a7a1');      % mesh lines drawn over the fluid
pal.fluid = hx('#86b6ef');     % tracked region (sequential ramp, step 250)
pal.series = [hx('#2a78d6'); hx('#eb6834'); hx('#1baf7a')];
ramp = {'#cde2fb', '#b7d3f6', '#9ec5f4', '#86b6ef', '#6da7ec', '#5598e7', '#3987e5', ...
    '#2a78d6', '#256abf', '#1c5cab', '#184f95', '#104281', '#0d366b'};
pal.ramp = cell2mat(cellfun(hx, ramp(:), 'UniformOutput', false));
pal.cmap = interp1(linspace(0, 1, 14), [hx('#fcfcfb'); pal.ramp], linspace(0, 1, 256));
end

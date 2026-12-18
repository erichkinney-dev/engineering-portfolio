function e4Figures(h, hArea)
%E4FIGURES Snapshot and area-conservation figures for the bird and panda.
%   e4Figures(h, hArea) tracks the bird (101) and panda (111) through the
%   vortex flow (T = 8) and writes to results/figures/:
%     e4_snapshots.{png,pdf}  4th order: the tracked region, filled exactly
%                             inside the spline boundary, over a Delaunay
%                             mesh of size h (default 1/32) at
%                             t = 0, T/4, T/2, 3T/4, T
%     e4_area.{png,pdf}       |A(t) - A(0)|/A(0) of the enclosed area for
%                             orders 4, 6, 8 with grid size hArea (default
%                             1/128); the exact flow preserves area

if nargin < 1
    h = 1/32;
end
if nargin < 2
    hArea = 1/128;
end
root = fileparts(fileparts(mfilename('fullpath')));
outDir = fullfile(root, 'results', 'figures');
if ~isfolder(outDir), mkdir(outDir); end

% palette (light mode; dataviz reference palette)
ink = hex('#0b0b0b'); ink2 = hex('#52514e'); gridColor = hex('#e4e3df');
mesh = hex('#a8a7a1');                 % mesh lines drawn over the fluid
fluid = hex('#86b6ef');                % tracked region (sequential ramp, step 250)
series = hex({'#2a78d6', '#eb6834', '#1baf7a'});
styles = {'-', '--', '-.'};

tests = testFactoryTriMARS;
ids = [101 111];
names = {'bird', 'panda'};

% --- snapshots -------------------------------------------------------------
fig = figure('Units', 'inches', 'Position', [0 0 7.2 2.95], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, 2, 5, 'TileSpacing', 'compact', 'Padding', 'compact');
for r = 1:2
    S = tests([tests.origId] == ids(r));
    m = trimars.mesh.generate(S.domain, h, 'Seed', 1);
    lens = S.factorHL*[1/S.rangeFactor 1]*h^(S.orderOfSoln/S.orderOfSpline);
    vel = trimars.track.velocity(S.vel, S.velPar);
    c = trimars.track.initCurves(S.shapesT0, S.orderOfSpline, mean(lens));
    times = (0:4)*S.te/4;
    for j = 1:5
        if j > 1
            c = trimars.track.trackInterface(c, times(j-1), times(j), S.Cr*h/S.uM, vel, lens, ...
                S.orderOfSoln, 'SplineOrder', S.orderOfSpline);
        end
        ax = nexttile(tl);
        B = drawRegion(ax, c, fluid);
        patch(ax, 'Faces', m.T, 'Vertices', m.P, 'FaceColor', 'none', 'EdgeColor', mesh, ...
            'EdgeAlpha', 0.8, 'LineWidth', 0.2);
        for k = 1:numel(B)
            plot(ax, B{k}(1,:), B{k}(2,:), 'Color', ink, 'LineWidth', 0.3);
        end
        axis(ax, 'equal'); axis(ax, 'off');
        xlim(ax, S.domain(1,:)); ylim(ax, S.domain(2,:));
        if r == 1
            title(ax, sprintf('t = %g', times(j)), 'FontSize', 9, 'FontWeight', 'normal', 'Color', ink);
        end
        if j == 1
            text(ax, -0.06, 0.5, names{r}, 'Units', 'normalized', 'Rotation', 90, ...
                'HorizontalAlignment', 'center', 'FontSize', 9, 'Color', ink);
        end
    end
end
exportgraphics(fig, fullfile(outDir, 'e4_snapshots.png'), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, 'e4_snapshots.pdf'), 'ContentType', 'image', 'Resolution', 300);
close(fig);

% --- area conservation -------------------------------------------------------
fig = figure('Units', 'inches', 'Position', [0 0 7.2 2.6], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
orderIds = {[101 102 103], [111 112 113]};
for r = 1:2
    ax = nexttile(tl);
    hold(ax, 'on');
    hl = gobjects(1, 3);
    yEnd = zeros(1, 3);
    for q = 1:3
        S = tests([tests.origId] == orderIds{r}(q));
        lens = S.factorHL*[1/S.rangeFactor 1]*hArea^(S.orderOfSoln/S.orderOfSpline);
        vel = trimars.track.velocity(S.vel, S.velPar);
        c = trimars.track.initCurves(S.shapesT0, S.orderOfSpline, mean(lens));
        ts = linspace(0, S.te, 65);
        A = zeros(size(ts));
        A(1) = totalArea(c);
        for j = 2:numel(ts)
            c = trimars.track.trackInterface(c, ts(j-1), ts(j), S.Cr*hArea/S.uM, vel, lens, ...
                S.orderOfSoln, 'SplineOrder', S.orderOfSpline);
            A(j) = totalArea(c);
        end
        rel = max(abs(A - A(1))/abs(A(1)), eps);
        hl(q) = semilogy(ax, ts, rel, styles{q}, 'Color', series(q,:), 'LineWidth', 1.5);
        yEnd(q) = rel(end);
    end
    % direct labels at the line ends, nudged apart by at least 0.45 decades
    [ly, ord] = sort(log10(yEnd));
    for q = 2:3
        ly(q) = max(ly(q), ly(q-1) + 0.45);
    end
    for q = 1:3
        text(ax, S.te + 0.15, 10^ly(q), sprintf('%dth', 2*ord(q) + 2), 'FontSize', 8, ...
            'Color', ink2, 'VerticalAlignment', 'middle');
    end
    set(ax, 'YScale', 'log', 'FontSize', 8, 'XColor', ink2, 'YColor', ink2, ...
        'GridColor', gridColor, 'GridAlpha', 1, 'Box', 'off', 'TickDir', 'out');
    grid(ax, 'on'); ax.XMinorGrid = 'off'; ax.YMinorGrid = 'off';
    xlim(ax, [0 S.te + 1]);
    xlabel(ax, 't', 'Color', ink2);
    if r == 1
        ylabel(ax, '|A(t) - A(0)| / A(0)', 'Color', ink2);
    end
    title(ax, sprintf('%s, h = 1/%d', names{r}, round(1/hArea)), 'FontSize', 9, ...
        'FontWeight', 'normal', 'Color', ink);
    legend(ax, hl, {'4th order', '6th order', '8th order'}, 'Location', 'southwest', ...
        'FontSize', 7, 'TextColor', ink2, 'Box', 'off');
end
exportgraphics(fig, fullfile(outDir, 'e4_area.png'), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, 'e4_area.pdf'), 'ContentType', 'vector');
close(fig);
end

function A = totalArea(c)
A = sum(arrayfun(@(cc) trimars.spline.area(cc.t, cc.cx, cc.cy), c));
end

function c = hex(s)
if ischar(s), s = {s}; end
c = zeros(numel(s), 3);
for k = 1:numel(s)
    c(k,:) = sscanf(s{k}(2:end), '%2x%2x%2x')'/255;
end
end

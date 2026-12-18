function meshFigure(h)
%MESHFIGURE Example Delaunay meshes: default quality and the roughest E3 setting.
%   meshFigure(h) writes results/figures/meshes.{png,pdf} with two meshes of
%   the unit square of size h (default 1/16): jitter 0.25 with 3 smoothing
%   passes, and jitter 0.5 without smoothing; the triangles with the smallest
%   angles are highlighted.

if nargin < 1
    h = 1/16;
end
root = fileparts(fileparts(mfilename('fullpath')));
outDir = fullfile(root, 'results', 'figures');
ink = [11 11 11]/255; ink2 = [82 81 78]/255; edge = [150 149 144]/255;
hi = [235 104 52]/255;                       % highlight: palette slot 2
fig = figure('Units', 'inches', 'Position', [0 0 5.2 2.7], 'Color', 'w', 'Visible', 'off');
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
cfg = {0.25, 3, 'jitter 0.25, smoothed'; 0.5, 0, 'jitter 0.5, unsmoothed'};
for k = 1:2
    m = trimars.mesh.generate([0 1; 0 1], h, 'Jitter', cfg{k,1}, 'Smooth', cfg{k,2}, 'Seed', 1);
    ax = nexttile(tl);
    patch(ax, 'Faces', m.T, 'Vertices', m.P, 'FaceColor', 'w', 'EdgeColor', edge, 'LineWidth', 0.4);
    hold(ax, 'on');
    thin = min(m.angles, [], 2) < 15;
    patch(ax, 'Faces', m.T(thin,:), 'Vertices', m.P, 'FaceColor', hi, 'FaceAlpha', 0.45, ...
        'EdgeColor', hi, 'LineWidth', 0.6);
    axis(ax, 'equal'); axis(ax, 'off');
    title(ax, sprintf('%s: min angle %.1f%s', cfg{k,3}, m.minAngle, char(176)), ...
        'FontSize', 8, 'FontWeight', 'normal', 'Color', ink);
    text(ax, 0.5, -0.06, sprintf('%d triangles; %d with an angle < 15%s', size(m.T, 1), ...
        nnz(thin), char(176)), 'Units', 'normalized', 'HorizontalAlignment', 'center', ...
        'FontSize', 7, 'Color', ink2);
end
exportgraphics(fig, fullfile(outDir, 'meshes.png'), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, 'meshes.pdf'), 'ContentType', 'vector');
close(fig);
end

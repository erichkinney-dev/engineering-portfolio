function P = drawRegion(ax, curves, faceColor)
%DRAWREGION Fill the region bounded by tracked curves exactly.
%   P = drawRegion(ax, curves, faceColor) fills, in axes ax, the region bounded
%   by the curves (struct array from trimars.track) and returns the sampled
%   boundary of each curve (cell array of 2-by-m arrays) for drawing on top.
%   The curves of a Yin set alternate in orientation with nesting depth, so
%   the region is the exclusive or of the interiors of all curves.

P = cell(1, numel(curves));
for k = 1:numel(curves)
    c = curves(k);
    P{k} = trimars.spline.evaluate(c.t, c.cx, c.cy, linspace(0, c.t(end), 20*size(c.pts, 2)));
end
if isscalar(curves)
    fill(ax, P{1}(1,:), P{1}(2,:), faceColor, 'EdgeColor', 'none');
else
    ws = warning('off', 'MATLAB:polyshape:repairedBySimplify');
    restore = onCleanup(@() warning(ws));
    region = polyshape(P{1}(1,:), P{1}(2,:));
    for k = 2:numel(P)
        region = xor(region, polyshape(P{k}(1,:), P{k}(2,:)));
    end
    plot(ax, region, 'FaceColor', faceColor, 'FaceAlpha', 1, 'EdgeColor', 'none');
end
hold(ax, 'on');
end

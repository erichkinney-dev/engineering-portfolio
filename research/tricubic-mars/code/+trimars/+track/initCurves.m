function curves = initCurves(shapes, order, maxLen)
%INITCURVES Grid-free initial curves for the benchmark shapes.
%   curves = trimars.track.initCurves(shapes, order, maxLen) builds one curve
%   (see trimars.track.makeCurve) per element of the shape struct array
%   shapes (fields type, pars, parent, children, material, as in the original
%   test factories). Markers lie on the exact shape, uniformly spaced so that
%   no piece is longer than maxLen; smooth parts use splines of the given
%   order and straight edges are linear blocks separated by kinks. Curve
%   orientation is (-1)^depth in the parent tree (roots counter-clockwise).
%
%   Supported types:
%     'ellipse'      pars = [cx cy a b], optional phi (rotation), [t0 t1]
%                    (parameter interval of an arc; default the full ellipse)
%     'slottedDisk'  pars = [cx cy R r s] (Zalesak; as the original geometry)
%     'polygon'      pars = [x1..xm, y1..ym], closed (first vertex repeated)
%     'markers'      fields pts (closed 2-by-(n+1) markers) and pars (blocks,
%                    as trimars.spline.fit): the shape is the spline through
%                    them; each block is resampled uniformly in its parameter,
%                    kinks kept (cubic blocks get the given order). The data
%                    must already have the orientation the tree implies.
%
%   Unlike the original initializeSplines, no markers are placed at Eulerian
%   grid crossings.

curves = struct('pts', {}, 'pars', {}, 't', {}, 'cx', {}, 'cy', {}, ...
    'parent', {}, 'children', {}, 'material', {});
for k = 1:numel(shapes)
    s = shapes(k);
    orient = orientation(shapes, k);
    switch s.type
        case 'ellipse'
            [pts, pars] = ellipseShape(s.pars, order, maxLen, orient);
        case 'slottedDisk'
            [pts, pars] = slottedDisk(s.pars, order, maxLen, orient);
        case 'polygon'
            [pts, pars] = polygonShape(s.pars, order, maxLen, orient);
        case 'markers'
            [pts, pars] = resampleMarkers(s.pts, s.pars, order, maxLen, orient);
        otherwise
            error('trimars:track:initCurves:type', 'unsupported shape type ''%s''', s.type);
    end
    curves(k) = trimars.track.makeCurve(pts, pars, s.parent, s.children, s.material);
end
end

function orient = orientation(shapes, k)
% As the original determineOrientationFromParentIDs.
depth = double(shapes(k).parent < 0);
p = shapes(k).parent;
while p > 0
    depth = depth + 1;
    p = shapes(p).parent;
end
orient = (-1)^depth;
end

function [pts, pars] = ellipseShape(p, order, maxLen, orient)
phi = 0;
tIntv = [0, 2*pi];
if numel(p) >= 5, phi = p(5); end
if numel(p) >= 7, tIntv = p(6:7); end
full = abs(tIntv(2) - tIntv(1) - 2*pi) < 1e-14;
pts = ellipseArc(p(1:2), p(3:4), phi, tIntv, maxLen);
if full
    pts(:, end) = pts(:, 1);
    pars = [order, size(pts, 2)];
else
    pts = [pts, pts(:, 1)];                 % close the arc with a chord
    pars = [order, size(pts, 2) - 1; 2, size(pts, 2)];
end
if orient < 0
    pts = pts(:, end:-1:1);
    if ~full
        pts = [pts(:, 2:end), pts(:, 2)];    % keep the chord as the last block
    end
end
end

function [pts, pars] = slottedDisk(p, order, maxLen, orient)
c = p(1:2); R = p(3); r = p(4); s = p(5);
assert(r < R && s < R, 'trimars:track:initCurves:slottedDisk', 'r and s must be less than R');
da = asin(s/R/2);
arc = ellipseArc(c, [R, R], 0, [3*pi/2 + da, 2*pi + 3*pi/2 - da], maxLen);
corner1 = [arc(1, end); c(2) + R - r];
corner2 = corner1 + [s; 0];
if orient > 0
    corners = [arc(:, end), corner1, corner2, arc(:, 1)];
else
    arc = arc(:, end:-1:1);
    corners = [arc(:, end), corner2, corner1, arc(:, 1)];
end
pts = arc;
pars = [order, size(arc, 2)];
for seg = 1:3
    q = segmentPoints(corners(:, seg), corners(:, seg+1), maxLen);
    pts = [pts, q(:, 2:end)]; %#ok<AGROW> three short segments
    pars = [pars; 2, size(pts, 2)]; %#ok<AGROW>
end
pts(:, end) = pts(:, 1);
end

function [pts, pars] = polygonShape(p, order, maxLen, orient)
m = floor(numel(p)/2);
v = [p(1:m); p(m+1:2*m)];
if orient < 0
    v = v(:, end:-1:1);
end
pts = v(:, 1);
for e = 1:m-1
    q = segmentPoints(v(:, e), v(:, e+1), maxLen);
    pts = [pts, q(:, 2:end)]; %#ok<AGROW>
end
pts(:, end) = pts(:, 1);
pars = [order, size(pts, 2)];
end

function [pts, pars] = resampleMarkers(P, parsIn, order, maxLen, orient)
% Uniform resampling of each block of the spline through the given markers.
[t, cx, cy] = trimars.spline.fit(P, parsIn);
sgn = sign(trimars.spline.area(t, cx, cy));
assert(sgn == orient, 'trimars:track:initCurves:orientation', ...
    'marker data has orientation %d, its place in the tree needs %d', sgn, orient);
n1 = size(P, 2);
if size(parsIn, 1) == 1 && parsIn(1, 2) == n1          % one periodic block
    m = max(3, ceil(t(end)/maxLen));
    pts = [trimars.spline.evaluate(t, cx, cy, (0:m-1)*(t(end)/m)), P(:, 1)];
    pars = [blockOrder(parsIn(1,1), order), m + 1];
    return;
end
ends = parsIn(:, 2)';
if size(parsIn, 1) == 1                                 % [order, 1]: kink at marker 1
    ends = n1;
end
starts = [1, ends(1:end-1)];
pts = P(:, 1);
pars = zeros(numel(ends), 2);
for b = 1:numel(ends)
    ta = t(starts(b)); tb = t(ends(b));
    m = max(1, ceil((tb - ta)/maxLen));
    q = trimars.spline.evaluate(t, cx, cy, ta + (1:m-1)*((tb - ta)/m));
    pts = [pts, q, P(:, ends(b))]; %#ok<AGROW> few blocks
    pars(b,:) = [blockOrder(parsIn(b,1), order), size(pts, 2)];
end
pts(:, end) = pts(:, 1);
if size(parsIn, 1) == 1
    pars = [pars(1,1), 1];
end
end

function o = blockOrder(dataOrder, order)
% cubic data blocks take the tracking order; linear blocks stay linear
o = order;
if dataOrder == 2
    o = 2;
end
end

function pts = ellipseArc(c, radii, phi, tIntv, maxLen)
% Counter-clockwise points on an ellipse arc, uniform in the parameter, with
% each piece no longer than maxLen (bounded by max(radii) times the step).
n = max(1, ceil(max(radii) * (tIntv(2) - tIntv(1)) / maxLen));
t = tIntv(1) + (0:n) * ((tIntv(2) - tIntv(1)) / n);
xy = [radii(1)*cos(t); radii(2)*sin(t)];
pts = [cos(phi), -sin(phi); sin(phi), cos(phi)] * xy + c(:);
end

function q = segmentPoints(a, b, maxLen)
n = max(1, ceil(norm(b - a) / maxLen));
q = a + (b - a) * ((0:n) / n);
q(:, end) = b;
end

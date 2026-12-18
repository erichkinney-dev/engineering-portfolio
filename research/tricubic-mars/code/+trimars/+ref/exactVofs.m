function vof = exactVofs(shape, m)
%EXACTVOFS Exact volume fractions of a benchmark shape in each triangle.
%   vof = trimars.ref.exactVofs(shape, m) for a shape struct (type, pars as
%   in the test factories) and a mesh m from trimars.mesh. Supported:
%     'ellipse'      with equal radii (a disk)
%     'slottedDisk'  pars = [cx cy R r s] (Zalesak; same geometry as
%                    trimars.track.initCurves)
%     'markers'      the spline through the given markers (see
%                    trimars.track.initCurves); a struct array of such shapes
%                    is one region bounded by all of them. The reference is
%                    the exact cut of these (fine) splines by trimars.clip.cutMesh.
%   Triangles entirely inside or outside the disk get exactly 1 or 0, so
%   rounding in far-away cells adds no error.

if all(strcmp({shape.type}, 'markers'))
    for k = numel(shape):-1:1
        ref(k) = trimars.track.makeCurve(shape(k).pts, shape(k).pars, shape(k).parent, ...
            shape(k).children, shape(k).material);
    end
    vof = trimars.clip.cutMesh(ref, m);
    return;
end
assert(isscalar(shape), 'trimars:ref:exactVofs:multi', 'only marker shapes may come as arrays');
switch shape.type
    case 'ellipse'
        p = shape.pars;
        assert(p(3) == p(4), 'trimars:ref:exactVofs:ellipse', 'only disks are supported');
        a = diskArea(p(1:2), p(3), m);
    case 'slottedDisk'
        p = shape.pars;
        c = p(1:2); R = p(3); r = p(4); s = p(5);
        a = diskArea(c, R, m);
        slot = [c(1) - s/2, c(1) + s/2, c(2) - 2*R, c(2) + R - r];   % xmin xmax ymin ymax
        a = a - diskSlotArea(c, R, slot, m);
    otherwise
        error('trimars:ref:exactVofs:type', 'no exact reference for ''%s''', shape.type);
end
vof = a./m.area;
end

function a = diskArea(c, R, m)
X = reshape(m.P(m.T, 1), [], 3);
Y = reshape(m.P(m.T, 2), [], 3);
d2 = (X - c(1)).^2 + (Y - c(2)).^2;
a = zeros(size(m.T, 1), 1);
inside = all(d2 < R^2, 2);
a(inside) = m.area(inside);
% distance from the centre to each triangle (zero if the centre is inside)
dist = sqrt(min(d2, [], 2));
for k = 1:3
    k2 = mod(k, 3) + 1;
    dist = min(dist, segDist(c, [X(:,k), Y(:,k)], [X(:,k2), Y(:,k2)]));
end
cin = pointInTri(c, X, Y);
dist(cin) = 0;
cut = ~inside & dist < R;
a(cut) = trimars.ref.diskPolygonArea(c, R, X(cut,:), Y(cut,:));
end

function a = diskSlotArea(c, R, slot, m)
% Area of disk-and-slot-and-triangle for triangles touching the slot box.
X = reshape(m.P(m.T, 1), [], 3);
Y = reshape(m.P(m.T, 2), [], 3);
a = zeros(size(m.T, 1), 1);
near = find(max(X, [], 2) > slot(1) & min(X, [], 2) < slot(2) & ...
            max(Y, [], 2) > slot(3) & min(Y, [], 2) < slot(4));
for q = near'
    poly = clipRect([X(q,:)', Y(q,:)'], slot);
    if size(poly, 1) >= 3
        a(q) = trimars.ref.diskPolygonArea(c, R, poly(:,1)', poly(:,2)');
    end
end
end

function poly = clipRect(poly, b)
% Sutherland-Hodgman clipping of a CCW polygon to the box [xmin xmax ymin ymax].
planes = {[1 0 -b(1)], [-1 0 b(2)], [0 1 -b(3)], [0 -1 b(4)]};   % n.p + c >= 0 inside
for k = 1:4
    if isempty(poly), return; end
    pl = planes{k};
    f = poly*pl(1:2)' + pl(3);
    n = size(poly, 1);
    outP = zeros(0, 2);
    for i = 1:n
        j = mod(i, n) + 1;
        if f(i) >= 0, outP(end+1,:) = poly(i,:); end %#ok<AGROW>
        if (f(i) >= 0) ~= (f(j) >= 0)
            t = f(i)/(f(i) - f(j));
            outP(end+1,:) = poly(i,:) + t*(poly(j,:) - poly(i,:)); %#ok<AGROW>
        end
    end
    poly = outP;
end
end

function d = segDist(c, a, b)
ab = b - a;
t = min(max(sum((c - a).*ab, 2)./sum(ab.^2, 2), 0), 1);
d = sqrt(sum((a + t.*ab - c).^2, 2));
end

function in = pointInTri(c, X, Y)
s1 = (X(:,2) - X(:,1)).*(c(2) - Y(:,1)) - (Y(:,2) - Y(:,1)).*(c(1) - X(:,1));
s2 = (X(:,3) - X(:,2)).*(c(2) - Y(:,2)) - (Y(:,3) - Y(:,2)).*(c(1) - X(:,2));
s3 = (X(:,1) - X(:,3)).*(c(2) - Y(:,3)) - (Y(:,1) - Y(:,3)).*(c(1) - X(:,3));
in = s1 >= 0 & s2 >= 0 & s3 >= 0;
end

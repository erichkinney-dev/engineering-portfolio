function a = diskPolygonArea(c, R, X, Y)
%DISKPOLYGONAREA Exact area of the intersection of a disk with convex polygons.
%   a = trimars.ref.diskPolygonArea(c, R, X, Y) for the disk of center c and
%   radius R and polygons whose vertex coordinates are the rows of X and Y
%   (counter-clockwise, one polygon per row; pad short polygons by repeating
%   their last vertex). The area is the sum over polygon edges AB of the
%   signed area of disk-and-triangle(c, A, B), each a combination of circular
%   sectors and triangles in closed form.

X = X - c(1);
Y = Y - c(2);
nv = size(X, 2);
a = zeros(size(X, 1), 1);
for k = 1:nv
    k2 = mod(k, nv) + 1;
    a = a + centreTriangle(X(:,k), Y(:,k), X(:,k2), Y(:,k2), R);
end
end

function s = centreTriangle(ax, ay, bx, by, R)
% Signed area of disk(0, R) intersected with triangle (0, A, B).
dx = bx - ax; dy = by - ay;
dd = dx.^2 + dy.^2;
ad = ax.*dx + ay.*dy;
disc = ad.^2 - dd.*(ax.^2 + ay.^2 - R^2);
sq = sqrt(max(disc, 0));
t1 = (-ad - sq)./dd;
t2 = (-ad + sq)./dd;
hit = dd > 0 & disc > 0 & t2 > 0 & t1 < 1;
tA = min(max(t1, 0), 1);
tB = min(max(t2, 0), 1);
p1x = ax + tA.*dx; p1y = ay + tA.*dy;
p2x = ax + tB.*dx; p2y = ay + tB.*dy;
s = sector(ax, ay, bx, by, R);                     % segment outside the disk
sIn = sector(ax, ay, p1x, p1y, R) + (p1x.*p2y - p1y.*p2x)/2 + sector(p2x, p2y, bx, by, R);
s(hit) = sIn(hit);
end

function s = sector(ux, uy, vx, vy, R)
s = R^2/2*atan2(ux.*vy - uy.*vx, ux.*vx + uy.*vy);
end

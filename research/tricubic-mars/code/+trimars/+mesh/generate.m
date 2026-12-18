function m = generate(domain, h, opts)
%GENERATE Quality unstructured Delaunay mesh of a rectangle.
%   m = trimars.mesh.generate(domain, h) meshes the rectangle
%   domain = [xmin xmax; ymin ymax] with edges of length about h:
%     1. boundary nodes split each side into round(side/h) equal parts;
%     2. interior nodes form an equilateral (hexagonal) lattice of spacing h,
%        each displaced by up to Jitter*h in a random direction, and nodes
%        closer than 0.4h to the boundary are dropped;
%     3. delaunayTriangulation, then Smooth iterations of Laplacian smoothing
%        of the interior nodes, re-triangulating after each.
%   Returns the trimars.mesh.info struct, plus fields domain, hTarget, opts.
%
%   Name-value options:
%     Jitter  displacement radius / h, in [0, 0.5] (default 0.25). Larger is
%             more irregular and lowers the minimum angle.
%     Smooth  smoothing iterations (default 3; 0 keeps the jittered lattice)
%     Seed    random seed (default 1); a private stream is used, so the
%             global random state is untouched

arguments
    domain (2,2) double
    h (1,1) double {mustBePositive}
    opts.Jitter (1,1) double {mustBeInRange(opts.Jitter, 0, 0.5)} = 0.25
    opts.Smooth (1,1) double {mustBeInteger, mustBeNonnegative} = 3
    opts.Seed (1,1) double = 1
end

x0 = domain(1,1); x1 = domain(1,2); y0 = domain(2,1); y1 = domain(2,2);
nx = max(1, round((x1 - x0)/h));
ny = max(1, round((y1 - y0)/h));
xs = linspace(x0, x1, nx + 1)';
ys = linspace(y0, y1, ny + 1)';
B = unique([xs, repmat(y0, nx+1, 1); xs, repmat(y1, nx+1, 1); ...
            repmat(x0, ny+1, 1), ys; repmat(x1, ny+1, 1), ys], 'rows');

dy = h*sqrt(3)/2;
rowsY = (y0 + dy/2 : dy : y1)';
I = cell(numel(rowsY), 1);
for r = 1:numel(rowsY)
    xr = (x0 + h*(0.5 + 0.5*mod(r, 2)) : h : x1)';
    I{r} = [xr, repmat(rowsY(r), numel(xr), 1)];
end
I = vertcat(I{:});
rs = RandStream('mt19937ar', 'Seed', opts.Seed);
rad = opts.Jitter*h*sqrt(rand(rs, size(I, 1), 1));
th = 2*pi*rand(rs, size(I, 1), 1);
I = I + rad.*[cos(th), sin(th)];
margin = 0.4*h;
inside = I(:,1) > x0 + margin & I(:,1) < x1 - margin & ...
         I(:,2) > y0 + margin & I(:,2) < y1 - margin;
I = I(inside, :);

nB = size(B, 1);
P = [B; I];
DT = delaunayTriangulation(P);
for it = 1:opts.Smooth
    E = edges(DT);
    E = [E; E(:, [2 1])];
    deg = accumarray(E(:,1), 1, [size(P,1) 1]);
    avg = [accumarray(E(:,1), P(E(:,2),1)), accumarray(E(:,1), P(E(:,2),2))] ./ deg;
    P(nB+1:end, :) = avg(nB+1:end, :);
    DT = delaunayTriangulation(P);
end
m = trimars.mesh.info(DT.Points, DT.ConnectivityList);
m.domain = domain;
m.hTarget = h;
m.opts = opts;
end

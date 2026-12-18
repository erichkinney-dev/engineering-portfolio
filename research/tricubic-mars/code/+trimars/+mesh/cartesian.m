function m = cartesian(domain, N)
%CARTESIAN Cartesian grid as a triangle mesh whose cells are the squares.
%   m = trimars.mesh.cartesian(domain, N) splits the rectangle
%   domain = [xmin xmax; ymin ymax] into N(1)-by-N(2) cells (N scalar: N-by-N),
%   each cut into two triangles along its lower-left to upper-right diagonal.
%   m.group(t) is the cell of triangle t, numbered as the original package's
%   md2id: (i-1)*Ny + j for the cell in column i (x) and row j (y), so
%   per-cell results can be compared directly. Also sets m.domain, m.hTarget
%   (the cell size in x) and m.cellArea.

if isscalar(N)
    N = [N N];
end
Nx = N(1); Ny = N(2);
[X, Y] = ndgrid(linspace(domain(1,1), domain(1,2), Nx + 1), ...
                linspace(domain(2,1), domain(2,2), Ny + 1));
P = [X(:), Y(:)];
vid = @(i, j) i + (j - 1)*(Nx + 1);           % vertex at grid corner (i, j)
[I, J] = ndgrid(1:Nx, 1:Ny);
I = I(:); J = J(:);
v00 = vid(I, J); v10 = vid(I+1, J); v01 = vid(I, J+1); v11 = vid(I+1, J+1);
T = [v00, v10, v11; v00, v11, v01];
cellId = (I - 1)*Ny + J;
m = trimars.mesh.info(P, T, [cellId; cellId]);
m.domain = domain;
m.hTarget = (domain(1,2) - domain(1,1))/Nx;
m.cellArea = accumarray(m.group, m.area);
end

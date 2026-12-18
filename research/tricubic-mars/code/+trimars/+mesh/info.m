function m = info(P, T, group)
%INFO Triangle mesh connectivity and quality.
%   m = trimars.mesh.info(P, T) for np-by-2 vertices P and nt-by-3
%   triangles T returns a struct with fields
%     P, T      vertices and triangles (T reordered counter-clockwise)
%     E         ne-by-2 unique edges (sorted vertex pairs)
%     TE        nt-by-3 edge ids; TE(:,k) is the edge opposite vertex k
%     N         nt-by-3 neighbour triangles across TE(:,k) (0 on the boundary)
%     area      nt-by-1 triangle areas
%     h         longest edge; hMean mean edge length
%     minAngle  smallest angle (degrees); angles nt-by-3 (degrees)
%     group     cell id of each triangle (default 1:nt), for meshes whose
%               cells are unions of triangles (e.g. Cartesian squares)
%     nCells    number of cells (max(group))

nt = size(T, 1);
if nargin < 3 || isempty(group)
    group = (1:nt)';
end
a = P(T(:,2),:) - P(T(:,1),:);
b = P(T(:,3),:) - P(T(:,1),:);
sa = (a(:,1).*b(:,2) - a(:,2).*b(:,1)) / 2;
cw = sa < 0;
T(cw, [2 3]) = T(cw, [3 2]);

edgesAll = [T(:,[2 3]); T(:,[3 1]); T(:,[1 2])];
[E, ~, ic] = unique(sort(edgesAll, 2), 'rows');
TE = reshape(ic, nt, 3);

N = neighbors(triangulation(T, P));
N(isnan(N)) = 0;

len = sqrt(sum((P(E(:,1),:) - P(E(:,2),:)).^2, 2));
L = len(TE);                                   % L(:,k) opposite vertex k
ang = zeros(nt, 3);
for k = 1:3
    o = mod(k + [0 1], 3) + 1;                 % the other two edges
    ang(:,k) = acosd(min(1, max(-1, (L(:,o(1)).^2 + L(:,o(2)).^2 - L(:,k).^2) ./ ...
        (2*L(:,o(1)).*L(:,o(2))))));
end

m = struct('P', P, 'T', T, 'E', E, 'TE', TE, 'N', N, 'area', abs(sa), ...
    'h', max(len), 'hMean', mean(len), 'minAngle', min(ang(:)), 'angles', ang, ...
    'group', group(:), 'nCells', max(group));
end

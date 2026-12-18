function [t, cx, cy] = fit(pts, pars)
%FIT Fit the cubic MARS boundary spline through the markers of one curve.
%   [t, cx, cy] = trimars.spline.fit(pts, pars) interpolates the 2-by-(n+1)
%   markers pts, parameterized by cumulative chord length t (1-by-(n+1),
%   t(1) = 0). cx and cy are n-by-4 local power-form coefficients: on
%   [t(j), t(j+1)], x = ((cx(j,1)*s + cx(j,2))*s + cx(j,3))*s + cx(j,4) with
%   s = t - t(j), and likewise y.
%
%   pars is nBlocks-by-2 with rows [order, index of the block's last marker],
%   as in the original generateSplineBdry (a scalar order means one block
%   ending at n+1):
%     [4, n+1]   closed curve, one periodic cubic (pts(:,end) == pts(:,1));
%     [4, 1]     one not-a-knot cubic from a kink at pts(:,1) back to it;
%     k rows     blocks separated by kinks, block b spanning markers
%                pars(b-1,2):pars(b,2) (block 1 starts at 1).
%   Order 4 blocks are not-a-knot cubics, order 2 blocks are linear, and a
%   block with fewer markers than its order is linear.
%
%   Replaces generateSplineBdry (csape/spapi), returning raw coefficient
%   arrays instead of pp structs.

nP = size(pts, 2) - 1;
if isscalar(pars)
    pars = [pars, nP + 1];
end
d = diff(pts, 1, 2);
h = sqrt(d(1,:).^2 + d(2,:).^2);
t = [0, cumsum(h)];

if size(pars, 1) == 1 && pars(1,2) == nP + 1
    if pars(1,1) == 4
        [cx, cy] = periodicCubic(pts, h);
    else
        [cx, cy] = linearPieces(pts, h);
    end
    return;
end

cx = zeros(nP, 4);
cy = zeros(nP, 4);
first = 1;
for b = 1:size(pars, 1)
    last = pars(b, 2);
    if size(pars, 1) == 1      % [order, 1]: one block around the whole curve
        last = nP + 1;
    end
    ids = first:last;
    pcs = first:last-1;
    % As in generateSplineBdry: a block of a multi-block curve needs at least
    % 4 markers to be cubic, while a single [4, 1] block always uses csape.
    if pars(b, 1) == 4 && (numel(ids) >= 4 || (size(pars, 1) == 1 && numel(ids) == 3))
        [cx(pcs,:), cy(pcs,:)] = notAKnotCubic(pts(:, ids), h(pcs));
    else
        [cx(pcs,:), cy(pcs,:)] = linearPieces(pts(:, ids), h(pcs));
    end
    first = last;
end
end

function [cx, cy] = linearPieces(p, h)
n = numel(h);
del = diff(p, 1, 2) ./ h;
cx = [zeros(n, 2), del(1,:)', p(1, 1:n)'];
cy = [zeros(n, 2), del(2,:)', p(2, 1:n)'];
end

function [cx, cy] = notAKnotCubic(p, h)
% Not-a-knot end conditions, as in MATLAB's spline.m.
n = numel(h) + 1;                    % number of points
h = h(:);
del = (diff(p, 1, 2) ./ h')';        % (n-1)-by-2 divided differences
if n == 3                            % the interpolant is one parabola
    c2 = (del(2,:) - del(1,:)) / (h(1) + h(2));
    slopes = [del(1,:) - c2*h(1); del(1,:) + c2*h(1); del(2,:) + c2*h(2)];
else
    x31 = h(1) + h(2);
    xn = h(n-1) + h(n-2);
    b = zeros(n, 2);
    b(2:n-1,:) = 3*(h(2:n-1).*del(1:n-2,:) + h(1:n-2).*del(2:n-1,:));
    b(1,:) = ((h(1) + 2*x31)*h(2)*del(1,:) + h(1)^2*del(2,:)) / x31;
    b(n,:) = (h(n-1)^2*del(n-2,:) + (2*xn + h(n-1))*h(n-2)*del(n-1,:)) / xn;
    % spline.m solves the row system s*c = b; this is the transposed form.
    c = spdiags([[x31; h(1:n-2); 0], [h(2); 2*(h(2:n-1) + h(1:n-2)); h(n-2)], ...
        [0; h(2:n-1); xn]], [-1 0 1], n, n);
    slopes = c.' \ b;
end
[cx, cy] = hermiteCoefs(p, h, del, slopes);
end

function [cx, cy] = periodicCubic(p, h)
% Periodic end conditions: C2 at every marker, including pts(:,1) = pts(:,end).
n = numel(h);                        % number of pieces = unknown slopes
h = h(:);
del = (diff(p, 1, 2) ./ h')';        % n-by-2
hp = [h(n); h(1:n-1)];               % length of the piece before marker j
dp = [del(n,:); del(1:n-1,:)];
b = 3*(h.*dp + hp.*del);
% Row j: h(j)*m(j-1) + 2*(hp(j)+h(j))*m(j) + hp(j)*m(j+1), indices cyclic.
% Write the cyclic matrix as T + u*v' with T tridiagonal (Sherman-Morrison),
% so the sparse solver takes its fast tridiagonal path.
dg = 2*(hp + h);
g = -dg(1);
dg(1) = dg(1) - g;
dg(n) = dg(n) - h(1)*hp(n)/g;
T = spdiags([[h(2:n); 0], dg, [0; hp(1:n-1)]], [-1 0 1], n, n);
u = zeros(n, 1);
u(1) = g;
u(n) = hp(n);
Y = T \ [b, u];
vy = Y(1, 1:2) + (h(1)/g)*Y(n, 1:2);
vz = Y(1, 3) + (h(1)/g)*Y(n, 3);
slopes = Y(:, 1:2) - Y(:, 3)*(vy/(1 + vz));
[cx, cy] = hermiteCoefs(p, h, del, [slopes; slopes(1,:)]);
end

function [cx, cy] = hermiteCoefs(p, h, del, s)
% Cubic Hermite pieces from end slopes s, as in MATLAB's pwch.
n = numel(h);
c = (del - s(1:n,:)) ./ h;
b = (s(2:n+1,:) - del) ./ h;
c1 = (b - c) ./ h;
c2 = 2*c - b;
cx = [c1(:,1), c2(:,1), s(1:n,1), p(1, 1:n)'];
cy = [c1(:,2), c2(:,2), s(1:n,2), p(2, 1:n)'];
end

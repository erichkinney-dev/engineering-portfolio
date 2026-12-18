function A = area(t, cx, cy, pieces)
%AREA Signed area integral of spline pieces, the integral of x dy.
%   A = trimars.spline.area(t, cx, cy) is the signed area enclosed by a
%   closed spline from trimars.spline.fit (positive if counter-clockwise),
%   by Green's theorem with exact polynomial integration over each piece.
%   A = trimars.spline.area(t, cx, cy, pieces) returns the integral of
%   x dy over each listed piece separately (a column vector).

if nargin < 4
    pieces = 1:size(cx, 1);
    total = true;
else
    total = false;
end
h = reshape(t(pieces + 1) - t(pieces), [], 1);
a = cx(pieces, [4 3 2 1]);            % ascending: a(:,i+1) multiplies s^i
b = cy(pieces, [4 3 2 1]);
% integral over [0,h] of x*y' = sum_{i>=0, j>=1} a_i*j*b_j * h^(i+j)/(i+j)
hp = h.^(1:6);
I = zeros(numel(pieces), 1);
for j = 1:3
    for i = 0:3
        I = I + a(:, i+1).*(j*b(:, j+1)).*hp(:, i+j)/(i+j);
    end
end
if total
    A = sum(I);
else
    A = I;
end
end

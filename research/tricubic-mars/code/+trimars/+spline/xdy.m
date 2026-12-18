function I = xdy(cx, cy, piece, sa, sb, x0)
%XDY Integral of (x - x0) dy over parts of spline pieces.
%   I = trimars.spline.xdy(cx, cy, piece, sa, sb, x0) integrates (x - x0) dy
%   along piece(k) of a spline (coefficients from trimars.spline.fit) from
%   local parameter sa(k) to sb(k), exactly. Shifting by a nearby x0 (e.g. a
%   vertex of the cell being integrated) keeps the result well conditioned;
%   over a closed loop the shift cancels. All inputs are vectors of equal
%   length except cx, cy.

piece = piece(:); sa = sa(:); sb = sb(:); x0 = x0(:);
a = cx(piece, [4 3 2 1]);            % ascending powers of s
b = cy(piece, [4 3 2 1]);
a(:,1) = a(:,1) - x0;
I = zeros(numel(piece), 1);
pa = sa.^(1:6);
pb = sb.^(1:6);
for j = 1:3
    for i = 0:3
        I = I + a(:, i+1).*(j*b(:, j+1)).*(pb(:, i+j) - pa(:, i+j))/(i+j);
    end
end
end

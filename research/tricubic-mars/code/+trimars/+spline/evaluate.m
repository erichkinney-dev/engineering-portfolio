function p = evaluate(t, cx, cy, tq, piece)
%EVALUATE Points on a boundary spline at parameter values.
%   p = trimars.spline.evaluate(t, cx, cy, tq) returns the 2-by-numel(tq)
%   points at parameters tq, for a spline from trimars.spline.fit. A
%   parameter at a break uses the piece to its right (the last break uses the
%   last piece), as fnval does; tq must lie in [t(1), t(end)].
%   p = trimars.spline.evaluate(t, cx, cy, tq, piece) skips the piece lookup
%   (most of the cost) when the piece index of each tq is already known.

if nargin < 5
    piece = discretize(min(max(tq, t(1)), t(end)), t);   % clamp rounding overshoot
end
piece = piece(:);
s = tq(:) - t(piece).';
X = cx(piece, :);
Y = cy(piece, :);
p = [(((X(:,1).*s + X(:,2)).*s + X(:,3)).*s + X(:,4)).'; ...
     (((Y(:,1).*s + Y(:,2)).*s + Y(:,3)).*s + Y(:,4)).'];
end

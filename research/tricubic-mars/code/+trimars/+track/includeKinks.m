function [pts, pars, perm] = includeKinks(pts, kid, order)
%INCLUDEKINKS Rotate markers so the first kink is marker 1; build spline pars.
%   [pts, pars, perm] = trimars.track.includeKinks(pts, kid, order) takes
%   sorted kink indices kid into the closed markers pts (2-by-(n+1)) and
%   returns the rotated markers, the nBlocks-by-2 pars for trimars.spline.fit
%   (every block of the given order, ending at each later kink and at n+1),
%   and the column permutation applied (pts_out = pts_in(:, perm)), so other
%   arrays aligned with pts can be rotated the same way.
%
%   Equivalent of the original includeKinks.

n1 = size(pts, 2);
perm = 1:n1;
if isempty(kid)
    pars = [order, n1];
    return;
end
if kid(1) ~= 1
    perm = [kid(1):n1, 2:kid(1)];
    pts = pts(:, perm);
end
if isscalar(kid)
    pars = [order, 1];
else
    kid = kid - kid(1) + 1;
    if kid(end) ~= n1
        kid = [kid, n1];
    end
    pars = [repmat(order, numel(kid) - 1, 1), kid(2:end)'];
end
end

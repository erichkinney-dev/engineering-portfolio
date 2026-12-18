function k = kinks(c)
%KINKS Kink points of a curve (the markers that end its spline blocks).
%   k = trimars.track.kinks(c) returns a 2-by-m array, empty for a single
%   periodic block. As in the original updateBreaksAndKinksFromSplines, a
%   multi-block curve lists every block end, so the kink at marker 1 also
%   appears as the closing marker n+1.

if size(c.pars, 1) > 1 || c.pars(1, 2) == 1
    k = c.pts(:, c.pars(:, 2));
else
    k = zeros(2, 0);
end
end

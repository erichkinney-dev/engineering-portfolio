function [pts, isNew] = splitLongEdges(newPts, oldPts, t, cx, cy, maxChdLen)
%SPLITLONGEDGES Insert pre-image markers so no advected chord exceeds maxChdLen.
%   [pts, isNew] = trimars.track.splitLongEdges(newPts, oldPts, t, cx, cy,
%   maxChdLen) checks the chords of the advected markers newPts. A chord j
%   longer than maxChdLen is split into nDiv = ceil(len/maxChdLen) parts by
%   inserting nDiv-1 points at equally spaced parameters of piece j of the
%   pre-advection spline (t, cx, cy through oldPts). Returns the pre-advection
%   markers with the insertions and a logical row marking inserted points,
%   which are the only ones that need advecting.
%
%   Vectorized equivalent of the original splitLongEdges.

d = diff(newPts, 1, 2);
len = sqrt(d(1,:).^2 + d(2,:).^2);
long = find(len > maxChdLen);
nOld = size(oldPts, 2);
if isempty(long)
    pts = oldPts;
    isNew = false(1, nOld);
    return;
end
nDiv = ceil(len(long) / maxChdLen);
nIns = zeros(1, nOld - 1);
nIns(long) = nDiv - 1;
posOld = (1:nOld) + [0, cumsum(nIns)];

piece = repelem(long, nDiv - 1);
nd = repelem(nDiv, nDiv - 1);
k = (1:numel(piece)) - repelem(cumsum(nDiv - 1) - (nDiv - 1), nDiv - 1);
tq = t(piece) + k.*(t(piece + 1) - t(piece))./nd;     % as linspace

pts = zeros(2, posOld(end));
pts(:, posOld) = oldPts;
pts(:, posOld(piece) + k) = trimars.spline.evaluate(t, cx, cy, tq, piece);
isNew = true(1, posOld(end));
isNew(posOld) = false;
end

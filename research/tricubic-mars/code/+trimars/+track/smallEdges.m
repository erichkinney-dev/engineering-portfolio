function rmId = smallEdges(pts, minChdLen, mustStay)
%SMALLEDGES Markers to remove so that no chord is shorter than minChdLen.
%   rmId = trimars.track.smallEdges(pts, minChdLen, mustStay) returns sorted
%   indices into the 2-by-(n+1) markers pts. For an interior short chord the
%   endpoint next to the shorter neighbouring chord is removed; a short first
%   or last chord removes marker 2 or n. Indices in mustStay (kinks) are never
%   removed, and of consecutive candidates every other one is kept.
%
%   Vectorized equivalent of the original locateSmallEdges.

d = diff(pts, 1, 2);
chdLen = sqrt(d(1,:).^2 + d(2,:).^2);
nChds = numel(chdLen);
short = chdLen < minChdLen;
if ~any(short)
    rmId = [];
    return;
end
pool = [];
if short(1)
    pool = 2;
end
if short(end)
    pool = [pool, nChds];
end
shortId = find(short(2:nChds-1)) + 1;
leftLonger = chdLen(shortId - 1) > chdLen(shortId + 1);
rmId = setdiff([shortId(leftLonger) + 1, shortId(~leftLonger), pool], mustStay);
if numel(rmId) < 2
    return;
end
% In each run of consecutive candidates keep the 1st, 3rd, ... (runs of one
% are removed).
runStart = [true, diff(rmId) ~= 1];
startIdx = find(runStart);
runLen = diff([startIdx, numel(rmId) + 1]);
runId = cumsum(runStart);
offset = (1:numel(rmId)) - startIdx(runId);
stay = runLen(runId) >= 2 & mod(offset, 2) == 0;
rmId = rmId(~stay);
end

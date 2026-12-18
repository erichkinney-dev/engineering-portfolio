function [ip, ie] = candidatePairs(boxP, boxE, origin, hb)
%CANDIDATEPAIRS Index pairs of boxes from two sets that overlap.
%   [ip, ie] = trimars.clip.candidatePairs(boxP, boxE, origin, hb) takes
%   boxes as rows [xmin xmax ymin ymax] and returns column vectors of all
%   pairs (ip(k), ie(k)) whose boxes overlap. Uses a uniform bucket grid of
%   cell size hb anchored at origin; fully vectorized.

[eId, eBk] = bucketsOf(boxE, origin, hb);
[pId, pBk] = bucketsOf(boxP, origin, hb);
% buckets that hold edges: sorted lists with start offsets
[eBk, ord] = sort(eBk);
eId = eId(ord);
[ub, first] = unique(eBk, 'first');
cnt = diff([first; numel(eBk) + 1]);
[found, loc] = ismember(pBk, ub);
pId = pId(found);
loc = loc(found);
n = cnt(loc);
ip = col(repelem(pId, n));
start = col(repelem(first(loc), n));
off = (1:sum(n))' - col(repelem(cumsum(n) - n, n)) - 1;
ie = col(eId(start + off));
% a pair sharing several buckets appears once per bucket
key = unique(ip*(size(boxE, 1) + 1) + ie);
ip = floor(key/(size(boxE, 1) + 1));
ie = key - ip*(size(boxE, 1) + 1);
keep = boxP(ip,1) <= boxE(ie,2) & boxE(ie,1) <= boxP(ip,2) & ...
       boxP(ip,3) <= boxE(ie,4) & boxE(ie,3) <= boxP(ip,4);
ip = ip(keep);
ie = ie(keep);
end

function [id, bk] = bucketsOf(box, origin, hb)
% (box id, bucket key) for every bucket each box touches.
ix0 = floor((box(:,1) - origin(1))/hb); ix1 = floor((box(:,2) - origin(1))/hb);
iy0 = floor((box(:,3) - origin(2))/hb); iy1 = floor((box(:,4) - origin(2))/hb);
nx = ix1 - ix0 + 1;
ny = iy1 - iy0 + 1;
n = nx.*ny;
id = col(repelem((1:size(box, 1))', n));
off = (1:sum(n))' - col(repelem(cumsum(n) - n, n)) - 1;     % 0-based within box
nxr = col(repelem(nx, n));
ix = col(repelem(ix0, n)) + mod(off, nxr);
iy = col(repelem(iy0, n)) + floor(off./nxr);
bk = ix*2^26 + iy;                                     % unique for |ix|,|iy| < 2^25
end

function v = col(v)
% repelem of a scalar returns a row; keep everything as columns
v = reshape(v, [], 1);
end

function [vof, out] = cutMesh(curves, m, opts)
%CUTMESH Volume fraction of a region bounded by spline curves in every triangle.
%   [vof, out] = trimars.clip.cutMesh(curves, m) returns, for each triangle
%   of the mesh m (trimars.mesh.info), the fraction of its area inside the
%   region bounded by curves (struct array from trimars.track; outer
%   boundaries counter-clockwise, holes clockwise, the region on the left).
%
%   By Green's theorem the area of region-and-triangle is the sum of the
%   integral of x dy over (a) the curve fragments inside the triangle and
%   (b) the parts of the triangle's edges inside the region, traversed
%   counter-clockwise; no clipped polygons are built. Steps:
%     1. candidate (spline piece, mesh edge) pairs from bounding boxes;
%     2. crossings: roots of n.(P(s) - A) for the edge's unit normal n, with
%        shared marker values at piece ends so no crossing is lost or doubled;
%     3. crossings within Tol of a mesh vertex snap to it (connector segments
%        keep the integral exact); enter/exit pairs closer than Tol on one
%        edge are dropped; tangencies give no crossing;
%     4. each curve segment between crossings belongs to the triangle on the
%        side the crossing direction indicates;
%     5. along an edge, the part before a crossing is inside exactly when the
%        curve crosses to the edge's left there; vertices of uncut regions get
%        their status by connected components of uncut edges;
%     6. triangles holding curve fragments sum their Green integrals; the
%        others take the status of their vertices.
%
%   Name-value option: Tol, the distance below which points are considered
%   coincident (default 1e-10*m.hMean).
%   out reports counts, consistency checks (all zero for a clean cut) and
%   the vof range.

arguments
    curves struct
    m struct
    opts.Tol double = []
end
tol = opts.Tol;
if isempty(tol)
    tol = 1e-10*m.hMean;
end
P = m.P; T = m.T; E = m.E;
nt = size(T, 1); np = size(P, 1); ne = size(E, 1);
out = struct('nCandidates', 0, 'nEdgeCrossings', 0, 'nVertexCrossings', 0, ...
    'nPairsDropped', 0, 'nCutTriangles', 0, 'segmentConflicts', 0, ...
    'alternationViolations', 0, 'statusConflicts', 0, 'nWindingTests', 0, ...
    'vofMin', NaN, 'vofMax', NaN);

%% 0. flatten the pieces of all curves (ordered by curve, then parameter)
nc = numel(curves);
nPc = arrayfun(@(c) size(c.cx, 1), curves(:));
nPieces = sum(nPc);
pCurve = reshape(repelem((1:nc)', nPc), [], 1);   % repelem of a scalar is a row
CX = vertcat(curves.cx);
CY = vertcat(curves.cy);
tS = cell2mat(arrayfun(@(c) c.t(1:end-1).', curves(:), 'UniformOutput', false));
H = cell2mat(arrayfun(@(c) diff(c.t).', curves(:), 'UniformOutput', false));
Q0 = cell2mat(arrayfun(@(c) c.pts(:, 1:end-1).', curves(:), 'UniformOutput', false));
Q1 = cell2mat(arrayfun(@(c) c.pts(:, 2:end).', curves(:), 'UniformOutput', false));
tEnd = arrayfun(@(c) c.t(end), curves(:));

%% 1. candidate pairs
bx = bezierCtrl(CX, H);
by = bezierCtrl(CY, H);
boxP = [min(bx, [], 2) - tol, max(bx, [], 2) + tol, min(by, [], 2) - tol, max(by, [], 2) + tol];
A = P(E(:,1), :); B = P(E(:,2), :);
boxE = [min(A(:,1), B(:,1)), max(A(:,1), B(:,1)), min(A(:,2), B(:,2)), max(A(:,2), B(:,2))];
[ip, ie] = trimars.clip.candidatePairs(boxP, boxE, min(P, [], 1), m.hMean);
out.nCandidates = numel(ip);

%% 2. crossings of spline pieces with edge lines
d = B(ie,:) - A(ie,:);
L = sqrt(sum(d.^2, 2));
nrm = [-d(:,2), d(:,1)]./L;                       % left unit normal of A->B
Cf = nrm(:,1).*CX(ip, 1:3) + nrm(:,2).*CY(ip, 1:3);
Cf(:,4) = sum(nrm.*(Q0(ip,:) - A(ie,:)), 2);
fH = sum(nrm.*(Q1(ip,:) - A(ie,:)), 2);
[s, k, dirn] = trimars.clip.cubicRoots(Cf, H(ip), Cf(:,4), fH);
pc = ip(k); ec = ie(k);
X = [horner(CX(pc,:), s), horner(CY(pc,:), s)];
Lk = L(k);
u = sum((X - A(ec,:)).*d(k,:), 2)./Lk.^2;
on = u.*Lk >= -tol & (1 - u).*Lk >= -tol;
[s, pc, ec, dirn, X, u, Lk] = deal(s(on), pc(on), ec(on), dirn(on), X(on,:), u(on), Lk(on));
vtx = zeros(size(s));
nearA = u.*Lk <= tol;
nearB = ~nearA & (1 - u).*Lk <= tol;
vtx(nearA) = E(ec(nearA), 1);
vtx(nearB) = E(ec(nearB), 2);
Tg = tS(pc) + s;

%% 3a. vertex crossings: one per passage of a curve near a vertex
isV = vtx > 0;
gap = 1e3*tol;
vC = pCurve(pc(isV)); vV = vtx(isV); vT = Tg(isV); vPc = pc(isV); vS = s(isV);
wrap = vT > tEnd(vC) - gap;                        % same passage as T ~ 0
vT(wrap) = vT(wrap) - tEnd(vC(wrap));
[~, ord] = sortrows([vC, vV, vT]);
[vC, vV, vT, vPc, vS] = deal(vC(ord), vV(ord), vT(ord), vPc(ord), vS(ord));
first = true(size(vC));
first(2:end) = vC(2:end) ~= vC(1:end-1) | vV(2:end) ~= vV(1:end-1) | diff(vT) > gap;
[vC, vV, vPc, vS] = deal(vC(first), vV(first), vPc(first), vS(first));
vX = [horner(CX(vPc,:), vS), horner(CY(vPc,:), vS)];   % curve point at the passage
out.nVertexCrossings = numel(vC);

%% 3b. edge crossings: drop enter/exit pairs closer than tol, merge duplicates
keep = ~isV;
[s, pc, ec, dirn, X, u, Lk] = deal(s(keep), pc(keep), ec(keep), dirn(keep), X(keep,:), u(keep), Lk(keep));
[~, ord] = sortrows([ec, u]);
[s, pc, ec, dirn, X, u, Lk] = deal(s(ord), pc(ord), ec(ord), dirn(ord), X(ord,:), u(ord), Lk(ord));
near = find(ec(2:end) == ec(1:end-1) & (u(2:end) - u(1:end-1)).*Lk(2:end) < tol);
drop = false(size(s));
for q = near'                                      % rare
    if drop(q) || drop(q+1)
        continue;
    end
    if dirn(q) ~= dirn(q+1)
        drop([q, q+1]) = true;                     % enter and leave within tol
    else
        drop(q+1) = true;                          % the same crossing twice
    end
end
out.nPairsDropped = nnz(drop);
[s, pc, ec, dirn, X] = deal(s(~drop), pc(~drop), ec(~drop), dirn(~drop), X(~drop,:));
nEC = numel(s);
out.nEdgeCrossings = nEC;

%% 4. triangles on each side of the crossed edges
[TL, TR] = edgeSides(T, m.TE, E, ne);
up = dirn > 0;                                     % moving to the left of A->B
beforeTri = TL(ec); afterTri = TR(ec);
beforeTri(up) = TR(ec(up)); afterTri(up) = TL(ec(up));

%% 5. splits along the curves, sorted by (curve, piece, s); segments start at splits
% columns: curve, piece, s, kind (1 edge / 2 vertex), index into its list
spl = [pCurve(pc), pc, s, ones(nEC, 1), (1:nEC)'; vC, vPc, vS, 2*ones(numel(vC), 1), (1:numel(vC))'];
spl = sortrows(spl, [1 2 3]);
nS = size(spl, 1);
nSpl = accumarray(spl(:,1), 1, [nc 1]);
splFirst = cumsum([1; nSpl(1:end-1)]);
nextIdx = (2:nS+1)';
hasS = nSpl > 0;
nextIdx(splFirst(hasS) + nSpl(hasS) - 1) = splFirst(hasS);   % cyclic per curve
prevIdx = zeros(nS, 1);
prevIdx(nextIdx) = 1:nS;
isE = spl(:,4) == 1;
segTri = zeros(nS, 1);
segTri(isE) = afterTri(spl(isE, 5));
endE = isE(nextIdx);
triEnd = zeros(nS, 1);
triEnd(endE) = beforeTri(spl(nextIdx(endE), 5));
both = isE & endE;
out.segmentConflicts = nnz(segTri(both) ~= triEnd(both));
segTri(~isE & endE) = triEnd(~isE & endE);
% segments bounded only by vertex crossings, and curves with no crossings:
% locate a point in the middle of the segment
splT = tS(spl(:,2)) + spl(:,3);
needLoc = find(segTri == 0);
noCross = find(~hasS);
q0 = splT(needLoc);
q1 = splT(nextIdx(needLoc));
cq = spl(needLoc, 1);
q1(q1 <= q0) = q1(q1 <= q0) + tEnd(cq(q1 <= q0));
locT = [mod((q0 + q1)/2, tEnd(cq)); tEnd(noCross)/2];
locC = [cq; noCross];
noCrossTri = zeros(nc, 1);
if ~isempty(locC)
    pq = zeros(numel(locC), 2);
    for q = 1:numel(locC)
        pq(q,:) = curvePoint(curves(locC(q)), locT(q));
    end
    tri = pointLocation(triangulation(T, P), pq);
    assert(~any(isnan(tri)), 'trimars:clip:cutMesh:outside', 'a curve leaves the mesh');
    segTri(needLoc) = tri(1:numel(needLoc));
    noCrossTri(noCross) = tri(numel(needLoc)+1:end);
end

%% 6. curve fragments: pieces cut at the splits inside them
nIn = accumarray(spl(:,2), 1, [nPieces 1]);
before = cumsum(nIn) - nIn;                        % splits in earlier pieces (all curves)
nFrag = nIn + 1;
fp = reshape(repelem((1:nPieces)', nFrag), [], 1);
pos = (1:numel(fp))' - reshape(repelem(cumsum(nFrag) - nFrag, nFrag), [], 1);
r0 = before(fp);
fa = zeros(size(fp));
inner = pos > 1;
fa(inner) = spl(r0(inner) + pos(inner) - 1, 3);
fb = H(fp);
right = pos <= nIn(fp);
fb(right) = spl(r0(right) + pos(right), 3);
% segment of each fragment: the split at its left end, else the last split
% before its piece in the same curve, else (wrap) the curve's last split
c = pCurve(fp);
leftRow = r0 + pos - 1;
wrapIt = ~inner & leftRow < splFirst(c);
leftRow(wrapIt) = splFirst(c(wrapIt)) + nSpl(c(wrapIt)) - 1;
fTri = zeros(size(fp));
withS = nSpl(c) > 0;
fTri(withS) = segTri(leftRow(withS));
fTri(~withS) = noCrossTri(c(~withS));
x0 = P(T(:,1), 1);
areaT = accumarray(fTri, trimars.spline.xdy(CX, CY, fp, fa, fb, x0(fTri)), [nt 1]);
% connectors between the curve point and the snapped vertex
vRows = find(~isE);
if ~isempty(vRows)
    vi = spl(vRows, 5);
    tb = segTri(prevIdx(vRows));
    ta = segTri(vRows);
    pv = P(vV(vi), :);
    areaT = areaT + accumarray(tb, segXdy(vX(vi,:), pv, x0(tb)), [nt 1]) ...
                  + accumarray(ta, segXdy(pv, vX(vi,:), x0(ta)), [nt 1]);
end
cutTri = unique(fTri);
out.nCutTriangles = numel(cutTri);

%% 7. vertex inside/outside status
onCurve = false(np, 1);
onCurve(vV) = true;
nCr = accumarray(ec, 1, [ne 1]);
cutEdge = nCr > 0;
brk = ec(2:end) ~= ec(1:end-1);
firstC = find([nEC > 0; brk]);
lastC = find([brk; nEC > 0]);
out.alternationViolations = nnz(ec(2:end) == ec(1:end-1) & dirn(2:end) == dirn(1:end-1));
kv = [reshape(E(ec(firstC), 1), [], 1); reshape(E(ec(lastC), 2), [], 1)];
ks = [reshape(dirn(firstC) > 0, [], 1); reshape(dirn(lastC) < 0, [], 1)];
keepK = ~onCurve(kv);
kv = kv(keepK);
ks = ks(keepK);
free = ~cutEdge & ~onCurve(E(:,1)) & ~onCurve(E(:,2));
comp = reshape(conncomp(graph(E(free,1), E(free,2), [], np)), [], 1);
nComp = max(comp);
has1 = accumarray(comp(kv), ks, [nComp 1], @max, false);
has0 = accumarray(comp(kv), ~ks, [nComp 1], @max, false);
out.statusConflicts = nnz(has1 & has0);
compStatus = double(has1);
compStatus(~has1 & ~has0) = NaN;
repV = accumarray(comp, (1:np)', [nComp 1], @min);
for q = find(isnan(compStatus))'
    if ~onCurve(repV(q))
        compStatus(q) = insideByWinding(curves, P(repV(q), :));
        out.nWindingTests = out.nWindingTests + 1;
    end
end
status = compStatus(comp);
status(onCurve) = NaN;

%% 8. parts of edges inside the region: sum (xp+xq)/2*(yq-yp) and (yq-yp), A->B
Ie = zeros(ne, 1); Dy = zeros(ne, 1);
if nEC > 0
    % the part ending at crossing j starts at A or at crossing j-1
    p = X([1; (1:nEC-1)'], :);
    p(firstC, :) = A(ec(firstC), :);
    q = X;
    in = dirn > 0;
    % the part after the last crossing of each edge ends at B
    p = [p; X(lastC, :)];
    q = [q; B(ec(lastC), :)];
    in = [in; dirn(lastC) < 0];
    ee = [ec; ec(lastC)];
    Ie = accumarray(ee, in.*(p(:,1) + q(:,1))/2.*(q(:,2) - p(:,2)), [ne 1]);
    Dy = accumarray(ee, in.*(q(:,2) - p(:,2)), [ne 1]);
end
needE = false(ne, 1);
needE(m.TE(cutTri, :)) = true;
whole = find(needE & ~cutEdge);
inW = status(E(whole, 1));
alt = isnan(inW);
inW(alt) = status(E(whole(alt), 2));
for q = find(isnan(inW))'
    inW(q) = insideByWinding(curves, (A(whole(q),:) + B(whole(q),:))/2);
    out.nWindingTests = out.nWindingTests + 1;
end
Ie(whole) = inW.*(A(whole,1) + B(whole,1))/2.*(B(whole,2) - A(whole,2));
Dy(whole) = inW.*(B(whole,2) - A(whole,2));
for kk = 1:3
    e = m.TE(cutTri, kk);
    sgn = 2*(TL(e) == cutTri) - 1;                 % +1 if traversed A->B (CCW)
    areaT(cutTri) = areaT(cutTri) + sgn.*(Ie(e) - x0(cutTri).*Dy(e));
end

%% 9. volume fractions
vof = zeros(nt, 1);
isCut = false(nt, 1);
isCut(cutTri) = true;
vof(isCut) = areaT(isCut)./m.area(isCut);
idxU = find(~isCut);
st = status(T(idxU, :));
vofU = max(st, [], 2, 'omitnan');
out.statusConflicts = out.statusConflicts + nnz(vofU ~= min(st, [], 2, 'omitnan'));
for q = find(isnan(vofU))'
    vofU(q) = insideByWinding(curves, mean(P(T(idxU(q),:), :), 1));
    out.nWindingTests = out.nWindingTests + 1;
end
vof(idxU) = vofU;
out.vofMin = min(vof);
out.vofMax = max(vof);
end

% -------------------------------------------------------------------------

function c = bezierCtrl(C, H)
% Bezier control coordinates of each cubic piece on [0, H] (convex hull).
b0 = C(:,4); b1 = C(:,3).*H; b2 = C(:,2).*H.^2; b3 = C(:,1).*H.^3;
c = [b0, b0 + b1/3, b0 + (2*b1 + b2)/3, b0 + b1 + b2 + b3];
end

function y = horner(C, x)
y = ((C(:,1).*x + C(:,2)).*x + C(:,3)).*x + C(:,4);
end

function [TL, TR] = edgeSides(T, TE, E, ne)
% Triangle on the left (A->B counter-clockwise in it) and right of each edge.
TL = zeros(ne, 1); TR = zeros(ne, 1);
nxt = [2 3 1];
tIds = (1:size(T, 1))';
for k = 1:3
    e = TE(:, k);
    left = T(:, nxt(k)) == E(e, 1);
    TL(e(left)) = tIds(left);
    TR(e(~left)) = tIds(~left);
end
end

function p = curvePoint(c, tq)
i = min(discretize(tq, c.t), size(c.cx, 1));
s = tq - c.t(i);
p = [horner(c.cx(i,:), s), horner(c.cy(i,:), s)];
end

function I = segXdy(p, q, x0)
% integral of (x - x0) dy along straight segments p -> q (rows)
I = ((p(:,1) + q(:,1))/2 - x0).*(q(:,2) - p(:,2));
end

function inside = insideByWinding(curves, q)
% Winding number of the curves around q from crossings of the ray to the right.
w = 0;
for c = curves(:)'
    H = diff(c.t).';
    Cf = [c.cy(:, 1:3), c.cy(:,4) - q(2)];
    f0 = c.pts(2, 1:end-1).' - q(2);
    fH = c.pts(2, 2:end).' - q(2);
    [s, k, dirn] = trimars.clip.cubicRoots(Cf, H, f0, fH);
    xr = ((c.cx(k,1).*s + c.cx(k,2)).*s + c.cx(k,3)).*s + c.cx(k,4);
    w = w + sum(dirn(xr > q(1)));
end
inside = double(w > 0);
end

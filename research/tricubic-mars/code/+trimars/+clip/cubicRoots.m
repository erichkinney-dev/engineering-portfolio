function [s, k, dirn] = cubicRoots(C, H, f0, fH)
%CUBICROOTS Sign changes of many cubics on [0, H], located to full precision.
%   [s, k, dirn] = trimars.clip.cubicRoots(C, H, f0, fH) considers the m
%   cubics f_i(s) = ((C(i,1)*s + C(i,2))*s + C(i,3))*s + C(i,4) on [0, H(i)].
%   f0 and fH (m-by-1) are the values used at s = 0 and s = H; callers pass
%   values shared with neighbouring intervals so a root at a shared endpoint
%   is found exactly once. A value of zero counts as positive.
%
%   Each cubic is split at its critical points into monotone pieces; every
%   piece whose end signs differ holds exactly one root, found by Newton's
%   method safeguarded by bisection. Returns the roots s (column), the index
%   k of the cubic each belongs to, and dirn = +1 where f increases through
%   the root and -1 where it decreases. Tangencies (an extremum touching zero
%   without a sign change) give no root.

m = size(C, 1);
H = H(:); f0 = f0(:); fH = fH(:);

% Critical points: roots of a*s^2 + b*s + c, kept only inside (0, H).
a = 3*C(:,1); b = 2*C(:,2); c = C(:,3);
r1 = nan(m, 1); r2 = nan(m, 1);
lin = a == 0 & b ~= 0;
r1(lin) = -c(lin)./b(lin);
disc = b.^2 - 4*a.*c;
qd = a ~= 0 & disc >= 0;
q = -(b(qd) + sign0(b(qd)).*sqrt(disc(qd)))/2;
r1(qd) = q./a(qd);
t2 = c(qd)./q;
t2(q == 0) = NaN;
r2(qd) = t2;
r1(~(r1 > 0 & r1 < H)) = NaN;
r2(~(r2 > 0 & r2 < H)) = NaN;
rlo = min(r1, r2);                       % min/max ignore NaN
rhi = max(r1, r2);

% Breakpoints [0, rlo, rhi, H]; a missing critical point repeats the previous
% breakpoint so every cubic has exactly three (possibly empty) subintervals.
X = [zeros(m, 1), rlo, rhi, H];
F = [f0, horner(C, rlo), horner(C, rhi), fH];
none = isnan(rlo);
X(none, 2) = 0;  F(none, 2) = f0(none);
X(none, 3) = 0;  F(none, 3) = f0(none);

lo = X(:, 1:3); hi = X(:, 2:4);
flo = F(:, 1:3); fhi = F(:, 2:4);
has = (flo >= 0) ~= (fhi >= 0);
[k, j] = find(has);
idx = sub2ind([m 3], k, j);
lo = lo(idx); hi = hi(idx); flo = flo(idx); fhi = fhi(idx);
dirn = 2*(fhi >= 0) - 1;
s = solveBracketed(C(k, :), lo, hi, flo, H(k));
end

function x = solveBracketed(C, lo, hi, flo, H)
% Newton iteration kept inside the bracket [lo, hi]; bisect when it leaves.
negLo = flo < 0;
x = (lo + hi)/2;
act = true(size(x));
for it = 1:100
    if ~any(act)
        break;
    end
    ia = find(act);
    xa = x(ia);
    Ca = C(ia, :);
    fx = horner(Ca, xa);
    dfx = (3*Ca(:,1).*xa + 2*Ca(:,2)).*xa + Ca(:,3);
    sameAsLo = (fx < 0) == negLo(ia);
    lo(ia(sameAsLo)) = xa(sameAsLo);
    hi(ia(~sameAsLo)) = xa(~sameAsLo);
    xn = xa - fx./dfx;
    out = ~(xn > lo(ia) & xn < hi(ia));
    xn(out) = (lo(ia(out)) + hi(ia(out)))/2;
    conv = fx == 0 | abs(xn - xa) <= 2*eps*H(ia) | hi(ia) - lo(ia) <= 2*eps*H(ia);
    x(ia) = xn;
    x(ia(fx == 0)) = xa(fx == 0);
    act(ia(conv)) = false;
end
end

function y = horner(C, x)
y = ((C(:,1).*x + C(:,2)).*x + C(:,3)).*x + C(:,4);
end

function y = sign0(x)
y = sign(x);
y(y == 0) = 1;
end

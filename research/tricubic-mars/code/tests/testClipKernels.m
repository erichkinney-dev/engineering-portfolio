function tests = testClipKernels
%TESTCLIPKERNELS Unit tests for the clipping kernels against brute force.
tests = functiontests(localfunctions);
end

function testCubicRootsMatchRoots(testCase)
rng(11);
m = 20000;
C = randn(m, 4);
C(1:5000, 1:2) = 1e-6*C(1:5000, 1:2);          % nearly linear, like short pieces
H = 0.5 + rand(m, 1);
f0 = C(:, 4);
fH = ((C(:,1).*H + C(:,2)).*H + C(:,3)).*H + C(:,4);
[s, k] = trimars.clip.cubicRoots(C, H, f0, fH);
nMine = accumarray(k, 1, [m 1]);
nRef = zeros(m, 1); worst = 0;
for i = 1:m
    r = roots(C(i, :));
    r = real(r(abs(imag(r)) < 1e-9 & real(r) > 0 & real(r) < H(i)));
    % ignore cubics with near-double roots (tangencies) for counting
    if numel(r) > 1 && min(diff(sort(r))) < 1e-6
        nRef(i) = NaN; continue;
    end
    nRef(i) = numel(r);
    if nRef(i) == nMine(i) && nRef(i) > 0
        worst = max(worst, max(abs(sort(r) - sort(s(k == i))) ./ H(i)));
    end
end
ok = ~isnan(nRef);
verifyEqual(testCase, nMine(ok), nRef(ok), 'root counts');
verifyLessThan(testCase, worst, 1e-9, 'root values vs roots()');
% residuals at the returned roots are at rounding level
res = abs(((C(k,1).*s + C(k,2)).*s + C(k,3)).*s + C(k,4)) ./ sum(abs(C(k,:)), 2);
verifyLessThan(testCase, max(res), 1e-14);
end

function testSharedEndpointCountedOnce(testCase)
% f crosses zero exactly at the shared endpoint of two intervals.
C1 = [0 0 1 -1];            % s - 1 on [0, 1]: root at s = 1
C2 = [0 0 1 0];             % s on [0, 1]: starts at 0
[s, k] = trimars.clip.cubicRoots([C1; C2], [1; 1], [-1; 0], [0; 1]);
verifyEqual(testCase, numel(s), 1);
verifyEqual(testCase, k, 1);
verifyEqual(testCase, s, 1, 'AbsTol', 1e-15);
end

function testTangencyNoRoot(testCase)
% (s - 0.5)^2 touches zero: no sign change, no crossing
C = [0 1 -1 0.25];
[s, ~] = trimars.clip.cubicRoots(C, 1, 0.25, 0.25);
verifyEmpty(testCase, s);
end

function testCandidatePairsBruteForce(testCase)
rng(5);
nb = 3000; ne = 4000;
ctrP = rand(nb, 2); ctrE = rand(ne, 2);
wP = 0.02*rand(nb, 2); wE = 0.05*rand(ne, 2);
boxP = [ctrP(:,1) - wP(:,1), ctrP(:,1) + wP(:,1), ctrP(:,2) - wP(:,2), ctrP(:,2) + wP(:,2)];
boxE = [ctrE(:,1) - wE(:,1), ctrE(:,1) + wE(:,1), ctrE(:,2) - wE(:,2), ctrE(:,2) + wE(:,2)];
[ip, ie] = trimars.clip.candidatePairs(boxP, boxE, [0 0], 1/32);
ov = boxP(:,1) <= boxE(:,2)' & boxE(:,1)' <= boxP(:,2) & ...
     boxP(:,3) <= boxE(:,4)' & boxE(:,3)' <= boxP(:,4);
[rp, re] = find(ov);
verifyEqual(testCase, sortrows([ip ie]), sortrows([rp re]));
end

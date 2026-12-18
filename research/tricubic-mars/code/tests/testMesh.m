function tests = testMesh
%TESTMESH Unit tests for the trimars.mesh layer.
tests = functiontests(localfunctions);
end

function testGenerateCoversDomain(testCase)
m = trimars.mesh.generate([0 1; 0 1], 1/16);
verifyEqual(testCase, sum(m.area), 1, 'AbsTol', 1e-13);
verifyTrue(testCase, all(m.area > 0));
verifyGreaterThan(testCase, m.minAngle, 20);
len = sqrt(sum((m.P(m.E(:,1),:) - m.P(m.E(:,2),:)).^2, 2));
verifyGreaterThan(testCase, min(len), 0.4/16);
verifyLessThan(testCase, max(len), 1.8/16);
checkNeighbours(testCase, m);
end

function testJitterLowersQuality(testCase)
good = trimars.mesh.generate([0 4; 0 4], 1/8);
rough = trimars.mesh.generate([0 4; 0 4], 1/8, 'Jitter', 0.5, 'Smooth', 0);
verifyLessThan(testCase, rough.minAngle, good.minAngle);
verifyEqual(testCase, sum(rough.area), 16, 'AbsTol', 1e-12);
end

function testSeedReproducible(testCase)
a = trimars.mesh.generate([0 1; 0 1], 1/8, 'Seed', 3);
b = trimars.mesh.generate([0 1; 0 1], 1/8, 'Seed', 3);
verifyEqual(testCase, a.P, b.P);
verifyEqual(testCase, a.T, b.T);
end

function testRefine4(testCase)
m = trimars.mesh.generate([0 1; 0 1], 1/8);
[f, parent] = trimars.mesh.refine4(m);
verifyEqual(testCase, size(f.T, 1), 4*size(m.T, 1));
verifyEqual(testCase, accumarray(parent, f.area), m.area, 'AbsTol', 1e-15);
verifyEqual(testCase, f.minAngle, m.minAngle, 'AbsTol', 1e-9);
verifyEqual(testCase, f.h, m.h/2, 'RelTol', 1e-12);
checkNeighbours(testCase, f);
end

function testCartesianCells(testCase)
m = trimars.mesh.cartesian([0 1; 0 1], [4 3]);
verifyEqual(testCase, size(m.T, 1), 24);
verifyEqual(testCase, m.cellArea, repmat(1/12, 12, 1), 'AbsTol', 1e-15);
% cell of the triangle containing (0.6, 0.9): column i = 3, row j = 3 -> (3-1)*3+3
c = mean(reshape(m.P(m.T', :), 3, [], 2), 1);
c = squeeze(c);
[~, t] = min(sum((c - [0.6 0.9]).^2, 2));
verifyEqual(testCase, m.group(t), 9);
end

function checkNeighbours(testCase, m)
[t, k] = find(m.N > 0);
u = m.N(sub2ind(size(m.N), t, k));
shared = m.TE(sub2ind(size(m.TE), t, k));
ok = any(m.N(u, :) == t, 2) & any(m.TE(u, :) == shared, 2);
verifyTrue(testCase, all(ok), 'neighbour relation is symmetric and shares the edge');
verifyEqual(testCase, nnz(m.N == 0), sum(accumarray(m.TE(:), 1) == 1), 'boundary edges');
end

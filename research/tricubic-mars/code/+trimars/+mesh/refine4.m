function [f, parent] = refine4(m)
%REFINE4 Nested 1-to-4 refinement of a triangle mesh at edge midpoints.
%   [f, parent] = trimars.mesh.refine4(m) splits every triangle of the
%   trimars.mesh.info struct m into four similar triangles (angles are
%   preserved, h halves). parent(c) is the coarse triangle containing fine
%   triangle c; children of triangle t are rows 4t-3:4t of f.T. Fine cells
%   inherit the coarse cell groups. Copies m.domain and halves m.hTarget when
%   present.

np = size(m.P, 1);
nt = size(m.T, 1);
mid = (m.P(m.E(:,1),:) + m.P(m.E(:,2),:)) / 2;
P = [m.P; mid];
a = m.T(:,1); b = m.T(:,2); c = m.T(:,3);
ma = np + m.TE(:,1); mb = np + m.TE(:,2); mc = np + m.TE(:,3);   % opposite a, b, c
T = zeros(4*nt, 3);
T(1:4:end, :) = [a, mc, mb];
T(2:4:end, :) = [mc, b, ma];
T(3:4:end, :) = [mb, ma, c];
T(4:4:end, :) = [ma, mb, mc];
parent = repelem((1:nt)', 4);
f = trimars.mesh.info(P, T, m.group(parent));
if isfield(m, 'domain'), f.domain = m.domain; end
if isfield(m, 'hTarget'), f.hTarget = m.hTarget/2; end
end

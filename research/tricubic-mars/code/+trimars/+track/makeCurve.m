function c = makeCurve(pts, pars, parent, children, material)
%MAKECURVE Build a curve struct for trimars.track.trackInterface.
%   c = trimars.track.makeCurve(pts, pars) fits the spline through the
%   closed markers pts (2-by-(n+1), pts(:,end) == pts(:,1)) with block
%   parameters pars (see trimars.spline.fit). Optional parent, children and
%   material record the curve's place in the Yin set (defaults 0, [], 1).
%   Fields: pts, pars, t, cx, cy, parent, children, material.

if nargin < 3, parent = 0; end
if nargin < 4, children = []; end
if nargin < 5, material = 1; end
[t, cx, cy] = trimars.spline.fit(pts, pars);
c = struct('pts', pts, 'pars', pars, 't', t, 'cx', cx, 'cy', cy, ...
    'parent', parent, 'children', children, 'material', material);
end

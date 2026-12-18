function vel = velocity(type, pars)
%VELOCITY Velocity field handle vel(p, t) for the benchmark tests.
%   vel = trimars.track.velocity(type, pars) returns a function of 2-by-n
%   points p and time t. Types (matched by substring, as in the original
%   velocityFactory, with the same formulas):
%     'translation'  pars = [ux uy]
%     'rotation'     pars = [cx cy omega]          (e.g. 'rotationZalesak')
%     'revRotation'  pars = [cx cy omega T]
%     'vortex'       pars = T                      ('vortex20', 'vortex80')
%     'deformation'  pars = [T n], n vortices (default 4)

if contains(type, 'translation')
    u = pars(1:2);
    vel = @(p, t) repmat(u(:), 1, size(p, 2));
elseif contains(type, 'revRotation')
    rc = pars(1:2); om = pars(3); T = pars(4);
    vel = @(p, t) cos(pi*t/T)*om*[rc(2) - p(2,:); p(1,:) - rc(1)];
elseif contains(type, 'rotation')
    rc = pars(1:2); om = pars(3);
    vel = @(p, t) om*[rc(2) - p(2,:); p(1,:) - rc(1)];
elseif contains(type, 'vortex')
    T = pars(1);
    vel = @(p, t) cos(pi*t/T)*[sin(pi*p(1,:)).^2.*sin(2*pi*p(2,:)); ...
                               -sin(pi*p(2,:)).^2.*sin(2*pi*p(1,:))];
elseif contains(type, 'deformation')
    T = pars(1);
    n = 4;
    if numel(pars) >= 2
        n = pars(2);
    end
    vel = @(p, t) +cos(pi*t/T)*[sin(n*pi*(p(1,:)+0.5)).*sin(n*pi*(p(2,:)+0.5)); ...
                                cos(n*pi*(p(1,:)+0.5)).*cos(n*pi*(p(2,:)+0.5))];
else
    error('trimars:track:velocity:type', 'unsupported velocity type ''%s''', type);
end
end

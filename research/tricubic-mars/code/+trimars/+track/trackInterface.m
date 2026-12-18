function [curves, chLenHist] = trackInterface(curves, t0, te, dt, vel, chdLenRange, orderInTime, opts)
%TRACKINTERFACE Evolve cubic MARS curves from t0 to te (grid-free).
%   [curves, chLenHist] = trimars.track.trackInterface(curves, t0, te, dt,
%   vel, chdLenRange, orderInTime) advances the struct array curves (fields
%   pts, pars, t, cx, cy; see trimars.track.makeCurve) through vel(p,t) with
%   explicit Runge-Kutta steps of size dt (the last one shortened to reach
%   te). Each step, for each curve:
%     1. advect the markers and kinks;
%     2. remove markers so no chord is shorter than chdLenRange(1) (<=3 passes);
%     3. fit the pre-advection spline, then insert pre-image markers so no
%        advected chord is longer than chdLenRange(2) (<=3 passes);
%     4. fit the new spline through the advected markers.
%   This is the original trackInterface without the Eulerian grid step (no
%   grid crossings inserted, no grid snapping). Only new markers are advected.
%   chLenHist rows are [time, total chord length, number of chords] of the
%   first curve after each step (row 1: t0).
%
%   opts (name-value): SplineOrder (default 4), Verbose (false).

arguments
    curves struct
    t0 (1,1) double
    te (1,1) double
    dt (1,1) double {mustBePositive}
    vel function_handle
    chdLenRange (1,2) double
    orderInTime (1,1) double
    opts.SplineOrder (1,1) double = 4
    opts.Verbose (1,1) logical = false
end

nSteps = round((te - t0)/dt);
chLenHist = zeros(nSteps + 2, 3);
chLenHist(1,:) = [t0, chordStats(curves(1).pts)];
% Stop when the remaining time is below the original's equal() tolerance.
tiny = max(2e4*eps*(te - t0), eps);
tjs = t0;
j = 0;
while te - tjs >= tiny
    tje = min(tjs + dt, te);
    j = j + 1;
    for s = 1:numel(curves)
        curves(s) = stepCurve(curves(s), tjs, tje, vel, chdLenRange, orderInTime, opts.SplineOrder);
    end
    chLenHist(j+1,:) = [tje, chordStats(curves(1).pts)];
    if opts.Verbose
        fprintf('  step %d: t = %.6g, markers = %d\n', j, tje, size(curves(1).pts, 2) - 1);
    end
    tjs = tje;
end
chLenHist = chLenHist(1:j+1, :);
end

function c = stepCurve(c, tjs, tje, vel, chdLenRange, orderInTime, order)
oldPts = c.pts;
oldKinks = trimars.track.kinks(c);
pts = trimars.track.rk(oldPts, tjs, tje, vel, orderInTime);
kinks = trimars.track.rk(oldKinks, tjs, tje, vel, orderInTime);

% 2. remove markers bounding short chords (kinks stay)
removed = false;
for pass = 1:3
    kid = trimars.track.nearestMarkers(kinks, pts);
    rmId = trimars.track.smallEdges(pts, chdLenRange(1), kid);
    if isempty(rmId)
        break;
    end
    keep = true(1, size(pts, 2));
    keep(rmId) = false;
    pts = pts(:, keep);
    oldPts = oldPts(:, keep);
    removed = true;
end

% 3. pre-advection spline, then split long advected chords in pre-image
kid = trimars.track.nearestMarkers(oldKinks, oldPts);
[oldPts, pars, perm] = trimars.track.includeKinks(oldPts, kid, order);
pts = pts(:, perm);
if ~removed && isequal(perm, 1:numel(perm)) && isequal(pars, c.pars)
    t = c.t; cx = c.cx; cy = c.cy;                 % unchanged: the current spline
else
    [t, cx, cy] = trimars.spline.fit(oldPts, pars);
end
for pass = 1:3
    [ins, isNew] = trimars.track.splitLongEdges(pts, oldPts, t, cx, cy, chdLenRange(2));
    if ~any(isNew)
        break;
    end
    adv = zeros(size(ins));
    adv(:, ~isNew) = pts;
    adv(:, isNew) = trimars.track.rk(ins(:, isNew), tjs, tje, vel, orderInTime);
    kid = trimars.track.nearestMarkers(oldKinks, ins);
    [oldPts, pars, perm] = trimars.track.includeKinks(ins, kid, order);
    pts = adv(:, perm);
    [t, cx, cy] = trimars.spline.fit(oldPts, pars);
end

% 4. new spline through the advected markers
kid = trimars.track.nearestMarkers(kinks, pts);
[pts, pars] = trimars.track.includeKinks(pts, kid, order);
[c.t, c.cx, c.cy] = trimars.spline.fit(pts, pars);
c.pts = pts;
c.pars = pars;
end

function st = chordStats(pts)
d = diff(pts, 1, 2);
len = sqrt(d(1,:).^2 + d(2,:).^2);
st = [sum(len), numel(len)];
end

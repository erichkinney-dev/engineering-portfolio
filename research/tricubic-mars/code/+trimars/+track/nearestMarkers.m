function kid = nearestMarkers(kinks, pts)
%NEARESTMARKERS Sorted unique indices of the markers nearest to each kink.
%   kid = trimars.track.nearestMarkers(kinks, pts) for 2-by-k kinks and
%   2-by-n markers pts. Equivalent of the original locateSubsetIndices
%   (which sorted all distances per kink instead of taking the minimum).

if isempty(kinks) || isempty(pts)
    kid = [];
    return;
end
kid = zeros(1, size(kinks, 2));
for k = 1:size(kinks, 2)
    [~, kid(k)] = min((pts(1,:) - kinks(1,k)).^2 + (pts(2,:) - kinks(2,k)).^2);
end
kid = unique(kid);
end

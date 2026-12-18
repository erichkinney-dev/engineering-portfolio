function [s1, sMax, ok, checks] = errorRow(s, order, richardson)
%ERRORROW Formatted error rows of a saved runTest result.
%   [s1, sMax, ok, checks] = errorRow(s, order, richardson) returns the
%   1-norm and max-norm rows 'e1 & rate & e2 & ...' of result s. A level whose
%   cut was inconsistent (cutMesh counters nonzero, i.e. the tracked curves
%   were no longer simple and disjoint) or whose volume fractions left [0, 1]
%   prints as INVALID and rates touching it as '-'; rates below 90% of order
%   (above the 1e-15 floor) are marked '*'. ok flags the valid errors;
%   checks is the sum of the counters over all levels.

ok = true(1, numel(s.levels));
checks = 0;
for k = 1:numel(s.levels)
    ci = s.levels(k).cutInfo;
    n = ci.segmentConflicts + ci.alternationViolations + ci.statusConflicts;
    checks = checks + n;
    ok(k) = n == 0 && ci.vofMin >= -1e-10 && ci.vofMax <= 1 + 1e-10;
end
if richardson                                   % errors compare levels k and k+1
    ok = ok(1:end-1) & ok(2:end);
end
s1 = fmt(s.err1, s.rate1, order, ok);
sMax = fmt(s.errMax, s.rateMax, order, ok);
end

function s = fmt(e, r, order, ok)
es = arrayfun(@(x) sprintf('%.2e', x), e, 'UniformOutput', false);
es(~ok) = {'INVALID'};
s = es{1};
for k = 1:numel(r)
    if ok(k) && ok(k+1)
        flag = '';
        if r(k) < 0.9*order && e(k+1) > 1e-15
            flag = '*';
        end
        rs = sprintf('%.2f%s', r(k), flag);
    else
        rs = '-';
    end
    s = [s, sprintf(' & %s & %s', rs, es{k+1})]; %#ok<AGROW>
end
end

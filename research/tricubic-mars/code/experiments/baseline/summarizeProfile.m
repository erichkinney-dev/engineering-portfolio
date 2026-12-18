function T = summarizeProfile(prof, mdFile, wallTime, nTop)
%SUMMARIZEPROFILE Write the top functions of a profile('info') result to Markdown.
%   T = summarizeProfile(prof, mdFile, wallTime) ranks functions by self time
%   and writes the 30 largest (or nTop) to mdFile, with each one's share of
%   wallTime. Returns the ranked table.

if nargin < 4
    nTop = 30;
end
ft = prof.FunctionTable;
names = string({ft.FunctionName})';
files = string({ft.FileName})';
total = [ft.TotalTime]';
calls = [ft.NumCalls]';
self = total;
for k = 1:numel(ft)
    if ~isempty(ft(k).Children)
        self(k) = total(k) - sum([ft(k).Children.TotalTime]);
    end
end
[~, base] = fileparts(files);
T = table(names, base, calls, self, total, 100*self/wallTime, ...
    'VariableNames', {'Function', 'File', 'Calls', 'SelfTime', 'TotalTime', 'SelfPct'});
T = sortrows(T, 'SelfTime', 'descend');
T = T(1:min(nTop, height(T)), :);

fid = fopen(mdFile, 'w');
closer = onCleanup(@() fclose(fid));
fprintf(fid, '# Profile summary\n\nWall time %.1f s. Ranked by self time.\n\n', wallTime);
fprintf(fid, '| Function | Calls | Self (s) | Total (s) | Self %% of wall |\n|---|---:|---:|---:|---:|\n');
for k = 1:height(T)
    fprintf(fid, '| `%s` | %d | %.2f | %.2f | %.1f |\n', T.Function(k), T.Calls(k), ...
        T.SelfTime(k), T.TotalTime(k), T.SelfPct(k));
end
end

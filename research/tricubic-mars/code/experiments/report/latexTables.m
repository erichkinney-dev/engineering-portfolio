function latexTables(outDir, lang)
%LATEXTABLES Write the paper's result tables (LaTeX, booktabs) from results/raw.
%   latexTables(outDir, lang) writes, to outDir (default paper/tables for
%   lang = 'en', thesis/tables for lang = 'zh', the Chinese thesis):
%     verify.tex    reference code vs this work on Cartesian grids (1-norm)
%     delaunay.tex  E1: benchmarks on independent Delaunay meshes (1-norm)
%     delaunay_max.tex  the same, max-norm
%     hl.tex        E1: sensitivity to h_L (vortex T=8, deformation)
%     quality.tex   E3: finest-level errors for four mesh-quality settings
%     complex.tex   E4: bird and panda
%   Errors are formatted as in the SISC 2018 tables (e.g. 3.53e-06); levels
%   whose cut was inconsistent (crossing curves) print as '--'.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
raw = fullfile(root, 'results', 'raw');
if nargin < 2
    lang = 'en';
end
if nargin < 1 || isempty(outDir)
    outDir = fullfile(root, 'paper', 'tables');
    if strcmp(lang, 'zh'), outDir = fullfile(root, 'thesis', 'tables'); end
end
if ~isfolder(outDir), mkdir(outDir); end
tests = testFactoryTriMARS;
tx = texts(lang);
fam = [{'vortexT2'; 'vortexT8'; 'vortexT8half'; 'deformation'; 'zalesak'}, tx.fam(:)];
hdrE1 = sprintf('%s $E_1$ %s', tx.errors, tx.rates);

% --- verification on Cartesian grids ----------------------------------------
L = {};
for f = 1:size(fam, 1)
    ids = [tests(strcmp({tests.name}, fam{f, 1})).origId];
    S = tests([tests.origId] == ids(1));
    L{end+1} = sprintf('\\multicolumn{11}{l}{\\emph{%s}%s$h = %s$} \\\\', fam{f, 2}, tx.sep, ...
        hList(S, 0, strcmp(S.errEval, 'richardson'))); %#ok<AGROW>
    for id = ids
        S = tests([tests.origId] == id);
        [e0, r0] = baseline(raw, id);
        s = loadIf(fullfile(raw, sprintf('new_cart_t%d.mat', id)));
        L{end+1} = sprintf('%s & %s & %s \\\\', hlLabel(S), tx.ref, cells(e0, r0, 9)); %#ok<AGROW>
        if isempty(s)
            L{end+1} = sprintf(' & %s & %s \\\\', tx.ours, cells([], [], 9)); %#ok<AGROW>
        else
            L{end+1} = sprintf(' & %s & %s \\\\', tx.ours, cells(s.err1, s.rate1, 9)); %#ok<AGROW>
        end
    end
    if f < size(fam, 1), L{end+1} = '\midrule'; end %#ok<AGROW>
end
writeTable(fullfile(outDir, 'verify.tex'), 'llccccccccc', ...
    sprintf('$h_L$ & %s & \\multicolumn{9}{c}{%s} \\\\', tx.code, hdrE1), L);

% --- E1: Delaunay meshes, paper parameters ------------------------------------
for norm = {'1', 'max'}
    L = {};
    for f = 1:size(fam, 1)
        ids = [tests(strcmp({tests.name}, fam{f, 1})).origId];
        S = tests([tests.origId] == ids(1));
        L{end+1} = sprintf('\\multicolumn{10}{l}{\\emph{%s}%s$h = %s$} \\\\', fam{f, 2}, tx.sep, ...
            hList(S, 1, strcmp(S.errEval, 'richardson'))); %#ok<AGROW>
        for id = ids
            S = tests([tests.origId] == id);
            pre = 'e1_del';
            if strcmp(S.errEval, 'richardson'), pre = 'e1_delN'; end
            s = loadIf(fullfile(raw, sprintf('%s_t%d_f100.mat', pre, id)));
            [e, r] = pick(s, norm{1});
            L{end+1} = sprintf('%s & %s \\\\', hlLabel(S), cells(e, r, 9, validOf(s, S))); %#ok<AGROW>
        end
        if f < size(fam, 1), L{end+1} = '\midrule'; end %#ok<AGROW>
    end
    name = 'delaunay.tex';
    if strcmp(norm{1}, 'max'), name = 'delaunay_max.tex'; end
    writeTable(fullfile(outDir, name), 'lccccccccc', ...
        sprintf('$h_L$ & \\multicolumn{9}{c}{%s $E_{%s}$ %s} \\\\', tx.errors, ...
        strrep(norm{1}, 'max', '\infty'), tx.rates), L);
end

% --- E1: h_L sensitivity ---------------------------------------------------------
L = {};
for name = {'vortexT8', 'deformation'}
    ids = [tests(strcmp({tests.name}, name{1})).origId];
    S = tests([tests.origId] == ids(1));
    L{end+1} = sprintf('\\multicolumn{10}{l}{\\emph{%s}%s$h = %s$} \\\\', ...
        fam{strcmp(fam(:,1), name{1}), 2}, tx.sep, hList(S, 1, false)); %#ok<AGROW>
    for id = ids
        S = tests([tests.origId] == id);
        for sc = [0.5 1 2]
            s = loadIf(fullfile(raw, sprintf('e1_del_t%d_f%03d.mat', id, round(100*sc))));
            T2 = S; T2.factorHL = sc*S.factorHL;
            [e, r] = pick(s, '1');
            L{end+1} = sprintf('%s & %s \\\\', hlLabel(T2), cells(e, r, 9, validOf(s, S))); %#ok<AGROW>
        end
    end
    L{end+1} = '\midrule'; %#ok<AGROW>
end
L(end) = [];
writeTable(fullfile(outDir, 'hl.tex'), 'lccccccccc', ...
    sprintf('$h_L$ & \\multicolumn{9}{c}{%s} \\\\', hdrE1), L);

% --- E3: mesh quality --------------------------------------------------------------
settings = [25 3; 50 3; 25 0; 50 0];
L = {};
for id = [1 2 3 14 15 16 22 23 24]
    S = tests([tests.origId] == id);
    row = sprintf('%s%s%s', tx.short.(S.name), tx.comma, hlLabel(S));
    for q = 1:4
        fs = dir(fullfile(raw, sprintf('e3_t%d_J%d_S%d_s*.mat', id, settings(q, :))));
        e1 = []; em = [];
        for i = 1:numel(fs)
            s = load(fullfile(fs(i).folder, fs(i).name));
            e1(end+1) = s.err1(end); em(end+1) = s.errMax(end); %#ok<AGROW>
        end
        row = sprintf('%s & %.2e & %.2e', row, mean(e1), mean(em));
    end
    L{end+1} = [row ' \\']; %#ok<AGROW>
end
hdr = sprintf(['& \\multicolumn{2}{c}{%s} & \\multicolumn{2}{c}{%s} ' ...
    '& \\multicolumn{2}{c}{%s} & \\multicolumn{2}{c}{%s} \\\\\n' ...
    '%s & $E_1$ & $E_\\infty$ & $E_1$ & $E_\\infty$ & $E_1$ & $E_\\infty$ & $E_1$ & $E_\\infty$ \\\\'], ...
    tx.quality{:}, tx.testHl);
writeTable(fullfile(outDir, 'quality.tex'), 'lcccccccc', hdr, L);

% --- E4: complex shapes ----------------------------------------------------------
L = {};
for grp = {[101 102 103], tx.bird; [111 112 113], tx.panda}'
    S = tests([tests.origId] == grp{1}(1));
    s = loadIf(fullfile(raw, sprintf('e4_del_t%d.mat', grp{1}(1))));
    hs = arrayfun(@(l) sprintf('1/%d', round(1/l.h)), s.levels, 'UniformOutput', false);
    L{end+1} = sprintf('\\multicolumn{10}{l}{\\emph{%s}%s$h = %s$} \\\\', grp{2}, tx.sep, strjoin(hs, ', ')); %#ok<AGROW>
    for id = grp{1}
        S = tests([tests.origId] == id);
        s = loadIf(fullfile(raw, sprintf('e4_del_t%d.mat', id)));
        [e, r] = pick(s, '1');
        L{end+1} = sprintf('%s & %s \\\\', hlLabel(S), cells(e, r, 9, validOf(s, S))); %#ok<AGROW>
    end
    L{end+1} = '\midrule'; %#ok<AGROW>
end
L(end) = [];
writeTable(fullfile(outDir, 'complex.tex'), 'lccccccccc', ...
    sprintf('$h_L$ & \\multicolumn{9}{c}{%s} \\\\', hdrE1), L);
fprintf('tables written to %s\n', outDir);
end

% -----------------------------------------------------------------------------

function s = loadIf(f)
s = [];
if isfile(f), s = load(f); end
end

function [e, r] = baseline(raw, id)
e = []; r = [];
f = dir(fullfile(raw, 'baseline', sprintf('testFactoryCubicMARS_t%d_g*.mat', id)));
f = f(~contains({f.name}, 'prof') & ~contains({f.name}, 'plot'));
if isempty(f), return; end
g = cellfun(@(n) str2double(regexprep(n, '.*_g(\d+).*', '$1')), {f.name});
[~, b] = max(g);
s = load(fullfile(f(b).folder, f(b).name));
v = s.ercVolOne(1, :);
v = v(1:find(v ~= 0, 1, 'last'));
e = v(1:2:end); r = v(2:2:end);
end

function [e, r] = pick(s, norm)
e = []; r = [];
if isempty(s), return; end
if strcmp(norm, '1')
    e = s.err1; r = s.rate1;
else
    e = s.errMax; r = s.rateMax;
end
end

function ok = validOf(s, S)
if isempty(s)
    ok = [];
    return;
end
[~, ~, ok] = errorRow(s, S.orderOfSoln, strcmp(S.errEval, 'richardson'));
end

function c = cells(e, r, nCols, ok)
% 'e1 & r1 & e2 & ...' padded with empty cells to nCols entries
if nargin < 4 || isempty(ok), ok = true(size(e)); end
parts = {};
for k = 1:numel(e)
    if ok(k), parts{end+1} = sprintf('%.2e', e(k)); else, parts{end+1} = '--'; end %#ok<AGROW>
    if k < numel(e)
        if ok(k) && ok(k+1), parts{end+1} = sprintf('%.2f', r(k)); else, parts{end+1} = '--'; end %#ok<AGROW>
    end
end
if isempty(e), parts = {'--'}; end
parts(end+1:nCols) = {''};
c = strjoin(parts, ' & ');
end

function s = hlLabel(S)
% h_L as written in the SISC paper: c h, c h^{3/2}, c h^2
a = S.orderOfSoln/S.orderOfSpline;
pw = {'h', 'h^{3/2}', 'h^2'};
p = pw{round(2*a) - 1};
if abs(S.factorHL - 1) < 1e-12
    s = sprintf('$%s$', p);
else
    s = sprintf('$%g%s$', S.factorHL, p);
end
end

function s = hList(S, coarser, richardson) %#ok<INUSD>
W = S.domain(1,2) - S.domain(1,1);
N = S.N0/2^coarser*2.^(0:S.nGrids + coarser - 1);
hs = arrayfun(@(n) sprintf('1/%g', n/W), N, 'UniformOutput', false);
s = strjoin(hs, ', ');
end

function tx = texts(lang)
% Table wording in English (paper) or Chinese (thesis).
switch lang
    case 'en'
        tx.fam = {'Vortex shear, $T=2$', 'Vortex shear, $T=8$', ...
            'Vortex shear, $T=8$, $t_e=T/2$ (Richardson)', 'Deformation, $T=2$', ...
            'Zalesak disk, one revolution'};
        tx.sep = '; '; tx.comma = ', ';
        tx.errors = 'errors'; tx.rates = 'and rates, coarsest grid first';
        tx.code = 'code'; tx.ref = 'reference code'; tx.ours = 'this work';
        tx.quality = {'jitter 0.25, smoothed', 'jitter 0.5, smoothed', ...
            'jitter 0.25, raw', 'jitter 0.5, raw'};
        tx.testHl = 'test, $h_L$';
        tx.short = struct('vortexT2', 'vortex', 'deformation', 'deform.', 'zalesak', 'Zalesak');
        tx.bird = 'Bird'; tx.panda = 'Panda';
    case 'zh'
        tx.fam = {'涡旋剪切流，$T=2$', '涡旋剪切流，$T=8$', ...
            '涡旋剪切流，$T=8$，$t_e=T/2$（Richardson 误差）', '变形流，$T=2$', ...
            'Zalesak 开槽圆盘，旋转一周'};
        tx.sep = '；'; tx.comma = '，';
        tx.errors = '误差'; tx.rates = '及收敛阶（网格由粗到细）';
        tx.code = '程序'; tx.ref = '原程序'; tx.ours = '本文';
        tx.quality = {'扰动 0.25，光顺', '扰动 0.5，光顺', '扰动 0.25，未光顺', '扰动 0.5，未光顺'};
        tx.testHl = '算例，$h_L$';
        tx.short = struct('vortexT2', '涡旋', 'deformation', '变形', 'zalesak', 'Zalesak');
        tx.bird = '小鸟'; tx.panda = '熊猫';
    otherwise
        error('latexTables:lang', 'lang must be ''en'' or ''zh''.');
end
end

function writeTable(file, spec, header, lines)
fid = fopen(file, 'w', 'n', 'UTF-8');
c = onCleanup(@() fclose(fid));
fprintf(fid, '%% generated by experiments/report/latexTables.m -- do not edit\n');
fprintf(fid, '\\begin{tabular}{%s}\n\\toprule\n%s\n\\midrule\n', spec, header);
fprintf(fid, '%s\n', lines{:});
fprintf(fid, '\\bottomrule\n\\end{tabular}\n');
end

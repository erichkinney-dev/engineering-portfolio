function [splines, chLenHist,improper] = trackInterfaceNoGrid(llc0, h, N, t0, te, dt, ...
    vel, velName, splines, orient, chdLenRange, orderInTime, ...
    maxNumDynamicKinksAllowed, pltStride, saveFig,improper)
% TEST FIXTURE: original trackInterface (package 2020-02) with the Eulerian grid
% step (original lines 220-227: intersectSplineWithGridLinesForBreaks and
% regularizeMarkers) removed. Reference for trimars.track.trackInterface.
% LGPLv3, see original/.
% return the interface at te by evloving it in velocity field from t0.
%
%%%%%%%%%%%%%%%%%%%%%
% Input Parameters  %
%%%%%%%%%%%%%%%%%%%%%
%
% llc0      : the lower-left corner of the cell indiced by (1,1),
% h         : the grid size,
% N         : [Nx, Ny], the number of cells in x- and y- directions.
%   The above three parameters define an Eulerian grid
%     and a positively-orientated (counter-clockwise) box.
% t0, te    : the initial time and ending time.
% dt        : the time step size.
% vel       : a function handle of the velocity field,
% velName   : the name of the velocity field,
% splines   : the initial location of the interface at t0,
%              see cutcells.m for its description.
% orient    : specifies the orientation of the splinegons to be outputed.
%               +1, -1: counter-clockwise and clockwise respectively.
% chdLenRange  : the range of chordal lengths to be enforced on splines.
% orderInTime  : the order of time Integration.

% pltStride : stride for plotting splinegons.
% saveFig   : the type of files to print the plotted figures.
%             an empty string means no saving, otherwise figures are saved.
%             other options are 'eps', 'png'.
%
% improper  : the same as that in cutcells
%
%%%%%%%%%%%%%%%%%%%%%
% Output Parameters %
%%%%%%%%%%%%%%%%%%%%%
%
%  spline   : the spline curves at te.
%  chLenHist: the evolution of the chordal length
%             the first column is the time, the second, the total length
%             the third the number of knots/markers.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

D=2;
fillColors = 'ybrgcmk';
maxNumPlots = 10;
n = round((te-t0)/dt);
if n==0 % return the initial condition if te==t0
    return;
end
[tru, tiny] = equal(1,1,h);
orderOfSpline = fnbrk(splines(1).xsp, 'order');
smallDistance = max(tiny, h^orderOfSpline);

if saveFig=='avi'
    aviobj = VideoWriter(['avi/',int2str(N),'.avi'], 'uncompressed AVI');
    open(aviobj);
end
histS = 1;   % by default, we only record history of the first spline.

% the major time loop
tjs = t0;
for j=1:n+2
    tje = tjs+dt;
    % make sure te is the ending time.
    if tje>te
        tje=te;
    end
    lastStep = equal(tjs,tje,te-t0);
    % plot the splinegons
    plotThisTimeStep = (mod(j-1,pltStride)==0 | lastStep) & pltStride>0;
    if plotThisTimeStep
        figure;
        nMaterials = size(splines,1);
        for m=1:nMaterials
            [splinegons, tags, splines(m,:)] = ...
                cutCells(llc0, h, N, splines(m,:), orient,1,improper);
            ids  = find(tags==orient);
            cids = [];
            if ~isempty(ids)
                cids = id2md(ids, N);
            end
            plotSplinegons(llc0, h, splinegons, cids, fillColors(m));
        end
        titleStr = ['time = ', num2str(tjs), '; '];
        if isempty(saveFig)
            title(titleStr);
        elseif saveFig=='avi'
            title(titleStr);
            F = getframe(gcf);
            writeVideo(aviobj, F);
        else
            jStr = int2str(j-1);
            if j<10
                pad = '000';
            elseif j<100
                pad = '00';
            elseif j<1000
                pad = '0';
            else
                pad = '';
            end
            matStr = '';
            if nMaterials>1
                matStr = ['m', int2str(nMaterials)];
            end
            fileName = ['../results/', saveFig, '/', velName, 'N',int2str(N),...
                        'step', pad, jStr, matStr, '.', saveFig];
            
            print(gcf, ['-d',saveFig], fileName);
            [ctrlPts, nK] = updateBreaksAndKinksFromSplines(splines);
            titleStr = [titleStr, '#Kinks=', int2str(nK), '; '];
            % put the coordinates of kinks in the title for nK=1-6.
            if nK>0 & nK<7
                for s=1:length(splines)
                    kinks = ctrlPts(s).kinks;
                    for kk=1:size(kinks,2)
                        % convert coordinates to string, 2-digits precision
                        kcords = ['(', num2str(kinks(1,kk),2), ',', ...
                                       num2str(kinks(2,kk),2), ')'];
                        titleStr = [titleStr, kcords, '; '];
                    end
                end
            end
            title(titleStr);
        end
        if j>maxNumPlots & mod(floor((j-1)/pltStride),maxNumPlots)==0
            close all
        end
    end
    if lastStep
        break;
    end

    % update the control points and parameters.
    ctrlPts = updateBreaksAndKinksFromSplines(splines);
    if j==1
        dist   = diff(ctrlPts(histS).pts,1,2);
        chdLen = sqrt(ones(1,2)*(dist.*dist));
        chLenHist(1,:) = [tjs, sum(chdLen(:)), length(chdLen(:))];
    end
    % update the improper intersections
    if ~isempty(improper)
    improper=[explicitRungeKutta(improper(1:2,:), tjs,tje,vel, orderInTime);...
        improper(3:4,:)];
    end
    % loop through all closed curves.
    for s=1:length(splines)
        if ~isempty(improper)
            Improchoose=improper(1:2,improper(3,:)==s|improper(4,:)==s);
        else
            Improchoose=[];
        end
        % advect the markers by an explicit RK method
        oldPts = ctrlPts(s).pts;
        pts  = explicitRungeKutta(oldPts, tjs,tje, vel, orderInTime);
        % Also update the kink positions.
        oldKinks = ctrlPts(s).kinks;
        kinks = explicitRungeKutta(oldKinks, tjs,tje,vel, orderInTime);
        Improid=[];
        if ~isempty(Improchoose)
        for i=1:size(Improchoose,2)
            addImid=find(equal(pts,Improchoose(:,i),h,1e-6));
            if length(addImid)~=1
                checkIm=pts-Improchoose;
                [~,addImid]=min((checkIm(1,:).^2+(checkIm(2,:).^2)).^(1/2));
            end
            Improid=[Improid,addImid];
            
        end
        end

        % remove small edges for at most three times
        removeCount = 0;
        while removeCount<3
            kid = locateSubsetIndices(kinks, pts);
            kid=[kid,Improid];
            rmId = locateSmallEdges(pts, chdLenRange(1), kid);
            if isempty(rmId)
                break;
            end
            stayId = setdiff([1:size(pts,2)], rmId);
            pts = pts(:,stayId);
            oldPts = oldPts(:,stayId);
            removeCount = removeCount+1;
        end

        % generate the spline corresponding to the points before advection
        kid = locateSubsetIndices(oldKinks, oldPts);
        [oldPts, pars] = includeKinks(oldPts, kid, orderOfSpline);
        [spln.xsp, spln.ysp] = generateSplineBdry(oldPts, pars);
        spln.pars = pars;
        % update pts from oldPts since includeKinks might change OldPts
        pts  = explicitRungeKutta(oldPts, tjs,tje, vel, orderInTime);
        
        % split long edges before advection for at most three times
        splitCount = 0;
        while splitCount<3
            [oldPts, noChange] = splitLongEdges(pts, spln, chdLenRange(2));
            if noChange
                break;
            else % regenerate the spline and update pts
                kid = locateSubsetIndices(oldKinks, oldPts);
                [oldPts, pars] = includeKinks(oldPts, kid, orderOfSpline);
                [spln.xsp, spln.ysp] = generateSplineBdry(oldPts, pars);
                spln.pars = pars;
                pts  = explicitRungeKutta(oldPts, tjs, tje, vel, orderInTime);
            end
            splitCount = splitCount + 1;
        end
        
        % Output nontrivial values of removeCount and splitCount
        % The increase of number of markers is also caused
        %  by intersecting the new spline with grid lines.
        if removeCount>0 | splitCount>0
            msg = ['       step ', int2str(j), ' had removeCount=', ...
                int2str(removeCount), '; splitCount=',int2str(splitCount)];
            disp(msg);
        end
        
        
        kid = locateSubsetIndices(kinks, pts);
       
        % generate the new splines
        % NOTE that the info of pts is absorbed into xsp and ysp.
        [pts, pars] = includeKinks(pts, kid, orderOfSpline);
        [splines(s).xsp, splines(s).ysp] = generateSplineBdry(pts, pars);
        % record the parameter array for the next time step.
        splines(s).pars = pars;

        % output the statistics on chordal lengths.
        dist   = diff(pts,1,2);
        chdLen = sqrt(ones(1,2)*(dist.*dist));
        totLen = sum(chdLen(:));
        ttt = fnbrk(splines(s).xsp, 'breaks');
        dtt = ttt(2:end)-ttt(1:end-1);
        disp(['     ', int2str(j), ': nB = ', int2str(length(ttt)), ...
              '; totalLength=', num2str(totLen),...
              '; max=', num2str(max(dtt)),...
              '; min=', num2str(min(dtt)),...
              '; max/min = ', num2str(max(dtt)/min(dtt)),...
              '; mean = ',num2str(mean(dtt)), ...
              '; std = ', num2str(std(dtt))]);
        % record for the histS-th spline
        if histS==s
            chLenHist(j+1,:) = [tje, totLen, length(chdLen(:))];
        end
    end
    
    % this is for debug only,
    %  the splinegons are not needed for interface tracking.
    if ~plotThisTimeStep
%        [splinegons, tags, splines] = cutCells(llc0, h, N, splines, orient);
    end
    tjs=tje;
    
end

if saveFig=='avi'
    close(aviobj);
end
end


% a helper function
function [ctrlPts, nK] = updateBreaksAndKinksFromSplines(splines)

nK = 0;
for s=1:length(splines)
    brks =  fnbrk(splines(s).xsp, 'breaks');
    pts  = [fnval(splines(s).xsp, brks);...
        fnval(splines(s).ysp, brks)];
    pars = splines(s).pars;
    kinks = [];
    if size(pars,1)>1 | pars(1, 2)==1
        kinks = pts(:,pars(:,2));
    end
    ctrlPts(s).pts   = pts;
    ctrlPts(s).kinks = kinks;
    nK = nK + size(kinks,2);
end
end


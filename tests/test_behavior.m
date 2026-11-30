function test_behavior()
%TEST_BEHAVIOR Boundary cases in the actual measurement/scoring functions.
setup_AMEDYST();
p=struct('TrialMaxDuration',4,'TravelMinDuration',0.1,'TravelMaxDuration',0.6, ...
    'HitTarget',4,'AnglesError',[0 10 20 30 360],'Points',[3 2 1 0]);
g=struct('CenterExitRadius',1,'RingRadius',10,'TargetXY',[10 0],'HitRadius',1);
s=ADAPT.NewMovement(0);
s=ADAPT.MovementStep(s,[0 0],[0 0],0.3,g,p);
s=ADAPT.MovementStep(s,[0 0],[12 0],0.6,g,p);
assert(s.Finished && s.ValidTiming && s.Hit && strcmp(s.Status,'hit'));
assert(abs(s.DepartureTime-0.325)<1e-12 && abs(s.EndTime-0.525)<1e-12);
% Terminal states cannot be overwritten by a later hit/crossing.
assert(isequaln(s,ADAPT.MovementStep(s,[12 0],[0 12],1,g,p)));
fast=ADAPT.NewMovement(0);
fast=ADAPT.MovementStep(fast,[0 0],[0 0],0.3,g,p);
fast=ADAPT.MovementStep(fast,[0 0],[12 0],0.34,g,p);
assert(strcmp(fast.Status,'too_fast') && ~fast.ValidTiming);
slow=ADAPT.NewMovement(0); slow.DepartureTime=0; slow.DepartureXY=[1 0];
slow=ADAPT.MovementStep(slow,[0 0],[12 0],0.9,g,p);
assert(strcmp(slow.Status,'too_slow') && ~slow.Hit && ~slow.ValidTiming);
assert(abs(slow.EndTime-0.6)<1e-12);
none=ADAPT.MovementStep(ADAPT.NewMovement(0),[0 0],[0 0],4.1,g,p);
assert(strcmp(none.Status,'no_response') && isnan(none.DepartureTime));
late=ADAPT.NewMovement(0); late.LastTime=4.1;
late=ADAPT.MovementStep(late,[0 0],[12 0],4.4,g,p);
assert(strcmp(late.Status,'no_response') && isnan(late.DepartureTime));
miss=ADAPT.MovementStep(ADAPT.NewMovement(0),[0 0],[0 12],0.5,g,p);
assert(strcmp(miss.Status,'miss') && miss.ValidTiming && ~miss.Hit);
assert(strcmp(miss.EndpointMethod,'ring_crossing') && abs(norm(miss.EndpointXY)-10)<1e-12);
% A hit still has its true, nonzero geometrical error.
hit=ADAPT.MovementStep(ADAPT.NewMovement(0),[0 0],[10 .5],0.5,g,p);
[angle,signed]=ADAPT.errorAngle(0,atan2d(hit.EndpointXY(2),hit.EndpointXY(1)));
assert(hit.Hit && angle>0 && signed>0);
[angle,signed]=ADAPT.errorAngle(160,-179);
assert(angle==21 && signed==21);
assert(ADAPT.errorAngle(-179,179)==2);
assert(ADAPT.ScoreTrial(true,true,1,false,p)==0);
assert(ADAPT.ScoreTrial(false,true,9,false,p)==0);
assert(ADAPT.ScoreTrial(true,false,1,true,p)==0);
assert(ADAPT.ScoreTrial(false,true,21,true,p)==1);
assert(ADAPT.ScoreTrial(true,true,5,true,p)==4);
% Real return, from the cue through movement, arrival and stable hold.
settings=ADAPT.JoystickSettings(); rest=settings.Rest;
r=[];
for t=0:0.01:1
    raw=[0.8 0];
    if t>=0.2, raw=[max(0.05,0.8-(t-0.2)*2.5) 0]; end
    r=ADAPT.ReturnStep(r,raw,t,[-1 -1 1 1],rest,[0 0],[0.8 0]);
    if r.Complete, break; end
end
assert(r.Complete && r.Required && r.MovementOnset>=0.2 && r.MovementOnset<=0.22);
assert(r.Arrival>=r.MovementOnset && r.StableAt-r.Arrival>=0.3-1e-9);
assert(abs((r.MovementOnset-r.Onset)+(r.Arrival-r.MovementOnset)+ ...
    (r.StableAt-r.Arrival)-(r.StableAt-r.Onset))<1e-12);
% A short return must never yield negative travel time when its entire
% distance is smaller than the ordinary movement-detection threshold.
r=[];
for t=0:0.01:0.7
    raw=[max(0.14,0.16-max(0,t-0.1)*0.2) 0];
    r=ADAPT.ReturnStep(r,raw,t,[-1 -1 1 1],rest,[0 0],[0.16 0]);
    if r.Complete, break; end
end
assert(r.Complete && r.Required && r.MovementOnset<=r.Arrival);
% An excursion resets the arrival/hold; it cannot be counted as stability.
r=[];
for t=0:0.01:0.7
    raw=[0.05 0]; if t>=0.15 && t<0.20, raw=[0.4 0]; end
    r=ADAPT.ReturnStep(r,raw,t,[-1 -1 1 1],rest,[0 0],[0.05 0]);
    if r.Complete, break; end
end
assert(r.Complete && r.Arrival>=0.2 && r.StableAt>=0.5-1e-9);
% Speed uses elapsed seconds even with irregular sampling intervals.
m=ADAPT.TrajectoryMetrics([0 0 0;0.1 0.3 0.4;0.3 0.9 1.2],0);
assert(abs(m.PeakVelocity-5)<1e-12);
testExport();
disp('PASS: outcomes, angle wrapping, score gates, return phases, speed and exports.');
end

function testExport()
folder=tempname; mkdir(folder);
cleanup=onCleanup(@()rmdir(folder,'s')); %#ok<NASGU>
rows=repmat(ADAPT.EmptyTrial(),3,1);
for i=1:3
    rows(i).Block=1; rows(i).Trial=i; rows(i).ReturnComplete=true;
    rows(i).ReactionTimeMs=i*100; rows(i).MovementTimeMs=200;
end
rows(1).ValidTiming=true; rows(1).HitTarget=1; rows(1).Status='hit';
rows(2).ValidTiming=true; rows(2).HitTarget=0; rows(2).Status='miss';
rows(3).ReactionTimeMs=900; rows(3).Status='too_slow';
t=struct2table(rows,'AsArray',true);
summary=ADAPT.BehaviorSummary(t);
assert(summary.Attempts==3 && summary.ValidTiming==2 && summary.Hits==1);
assert(summary.MeanReactionTimeMs==150);
session.DataFile=fullfile(folder,'session');
session.SubjectID='test'; session.OperationMode='FastDebug';
session.InputMethod='Mouse'; session.BehaviorSchemaVersion=2;
session.TaskData.Trials=t;
session.TaskData.SR=struct('Header',{{'TimeS','CursorXpx','CursorYpx','CursorRpx','CursorThetaDeg'}},'Data',zeros(2,5));
session.TaskData.OutRecorder=struct('Header',{{'Block','Trial'}},'Data',[1 1;1 2;1 3]);
session.TaskData.InRecorder=session.TaskData.OutRecorder;
session.TaskData.RR=struct('Header',{{'event_name','onset_s','duration_s'}}, ...
    'Data',{{'StartTime',0,1;'StopTime',1,0}});
session.Stats.BehaviorByBlock=summary;
ADAPT.ExportBehavior(session);
out=readtable([session.DataFile '_behavior.csv']);
assert(height(out)==3 && ismember('ReturnTravelTimeMs',out.Properties.VariableNames));
assert(all(out.SchemaVersion==2) && all(strcmp(out.SubjectID,'test')));
saved=load([session.DataFile '_IN.mat']);
assert(isequal(saved.inD,[1 1;1 2;1 3]) && isequal(saved.inHeader,{'Block','Trial'}));
end

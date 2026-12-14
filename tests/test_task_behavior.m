function test_task_behavior(outputMode)
if nargin<1, outputMode='Off'; end
%TEST_TASK_BEHAVIOR Run the real task engine against deterministic fake I/O.
% Covers hits, misses, timing failures, no response, interrupted return and
% an exception during acquisition. No physical display, key or port is used.
root=setup_AMEDYST();
previousPath=path; previousFolder=pwd;
global S TaskTestIO TriggerTestIO prevX prevY newX newY
previousS=S; previousTrigger=TriggerTestIO;
previousCursor={prevX,prevY,newX,newY};
fixture=fullfile(root,'tests','fixtures','task_io');
cleanup=onCleanup(@()restoreEnvironment(previousS,previousCursor,previousPath,previousFolder,previousTrigger)); %#ok<NASGU>
addpath(fixture,'-begin'); cd(fixture);
if ~strcmp(outputMode,'Off')
    triggerFixture=fullfile(root,'tests','fixtures','trigger_io');
    addpath(triggerFixture,'-begin');
    clear OpenParPort WriteParPort CloseParPort IOPort WaitSecs
    assert(strcmp(which('OpenParPort'),fullfile(triggerFixture,'OpenParPort.m')));
end
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices
for scenario=1:4
    TaskTestIO=struct('Time',0,'Mode','wait','Trial',0,'OutOnset',0, ...
        'ReturnOnset',0,'Target',[0 0],'ReturnFrom',[0 0],'Input',[0 0], ...
        'Peripheral',false,'ReturnInstruction',false, ...
        'EscapeDuringReturn',scenario==2,'FailDuringOut',scenario==3);
    TaskTestIO.FullSession=scenario==4;
    S=struct('InputMethod','Mouse','OperationMode','FastDebug','Verbosity',0, ...
        'ParPort',outputMode,'Environement','MEG');
    S.MEG=struct('Counterbalance',1);
    S.Parameters=GetParameters();
    S.Joystick.Center=[0 0];
    S.Joystick.RestHistory=struct('Block',{},'Trial',{},'Onset',{}, ...
        'Duration',{},'RawCenter',{},'SampleCount',{},'NormalizedRange',{});
    S.PTB=struct('wPtr',1,'wRect',[0 0 1000 1000],'FPS',140, ...
        'CenterH',500,'CenterV',500,'oldLevel',0);
    S=MEG.ApplyDisplayGeometry(S);
    S.xmin_ymin_xmax_ymax=[-30000 -30000 30000 30000];
    S.Task='ADAPT';
    prevX=0; prevY=0; newX=0; newY=0;
    if ~strcmp(outputMode,'Off'), TriggerTestIO=triggerFixtureState(); end
    Common.PrepareParPort();
    if scenario==3
        try, ADAPT.Task(); error('Test:ExpectedFailure','Expected simulated error.');
        catch err, assert(strcmp(err.identifier,'Test:SimulatedInput')); end
        assert(strcmp(S.TaskData.SessionStatus,'error'));
        assert(height(S.TaskData.Trials)==1 && ~S.TaskData.Trials.ReturnComplete);
        assert(S.TaskData.SR.SampleCount>0);
        Common.CloseTriggerPorts();
        continue
    end
    result=ADAPT.Task(); t=result.Trials;
    if scenario==4
        assert(strcmp(result.SessionStatus,'complete') && height(t)==176);
        assert(all(t.ReturnComplete) && isequal(unique(t.Block)',0:8));
        assert(all(t.Points(t.ScoringEnabled==0)==0));
        assert(all(t.ScoringEnabled==0) && all(~t.ScoreFeedbackVisible));
        assert(all(t.Points==0) && all(strcmp(t.ScoringRule,'none')));
        adapted=t.RotationDeg~=0 & t.ValidTiming & t.HitTarget==1;
        assert(any(adapted) && all(abs(t.AbsoluteErrorDeg(adapted))<1e-6));
        trace=TaskTestIO.FrameTrace;
        blue=all(trace(:,3:5)==[0 0 255],2);
        white=all(trace(:,3:5)==[255 255 255],2);
        assert(any(blue) && any(white & trace(:,2)==0));
        assert(all(trace(blue,2)==0) && all(trace(blue,6)==0));
        assert(all(ismember(TaskTestIO.Messages,{'Trop rapide','Trop lent'})));
        assert(any(strcmp(TaskTestIO.Messages,'Trop rapide')));
        assert(any(strcmp(TaskTestIO.Messages,'Trop lent')));
        assert(all(diff(cell2mat(result.RR.Data(:,2)))>=-1e-9));
        checkTriggers(result,outputMode);
        Common.CloseTriggerPorts();
        continue
    end
    assert(strcmp(result.SessionStatus,'interrupted'));
    if scenario==1
        assert(height(t)==5 && size(result.OutRecorder.Data,1)==5);
        assert(size(result.InRecorder.Data,1)==5);
        assert(isequal(t.Status,{'hit';'miss';'too_fast';'too_slow';'no_response'}), ...
            'Unexpected simulated outcomes: %s',strjoin(t.Status,', '));
        assert(isequal(t.ValidTiming,[true;true;false;false;false]));
        assert(all(t.ReturnComplete) && t.ReturnRequired(5)==0);
        assert(all(isfinite(t.ReturnReactionTimeMs(1:4))));
        assert(all(isfinite(t.ReturnTravelTimeMs(1:4))));
        assert(all(t.Points==0)); % scoring disabled in these baseline trials
        assert(isnan(t.ReactionTimeMs(5)) && isnan(t.AbsoluteErrorDeg(5)));
        assert(all(diff(result.SR.Data(:,1))>0));
        assert(all(diff(cell2mat(result.RR.Data(:,2)))>=-1e-9));
        assert(result.SR.Columns==11 && all(isnan(result.SR.Data(:,8:9)),'all'));
    else
        assert(height(t)==1 && t.ValidTiming && ~t.ReturnComplete);
        assert(isfinite(t.ReturnReactionTimeMs) && isnan(t.ReturnTotalTimeMs));
        assert(size(result.OutRecorder.Data,1)==1 && size(result.InRecorder.Data,1)==1);
    end
    checkTriggers(result,outputMode);
    Common.CloseTriggerPorts();
end
disp('PASS: real task engine and recorders with simulated outcomes, returns and interruption.');

end

function restoreEnvironment(previousS,previousCursor,previousPath,previousFolder,previousTrigger)
global S prevX prevY newX newY TaskTestIO TriggerTestIO
Common.CloseTriggerPorts();
S=previousS; TriggerTestIO=previousTrigger;
[prevX,prevY,newX,newY]=previousCursor{:};
cd(previousFolder); path(previousPath);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices
TaskTestIO=[];
clear OpenParPort WriteParPort CloseParPort IOPort WaitSecs
clear Common.OpenCOMArduinoPort
end

function checkTriggers(result,outputMode)
log=result.TriggerLog;
if strcmp(outputMode,'Off')
    assert(all(~log.Sent) && all(strcmp(log.Status,'disabled')));
else
    assert(all(log.Sent) && all(strcmp(log.Output,outputMode)));
    assert(all(log.WriteCallTimeS>=log.EventTimeS-1e-9));
end
assert(sum(strcmp(log.Event,'SessionStart'))==1);
if strcmp(result.SessionStatus,'complete')
    trialStart=log(strcmp(log.Event,'TrialStart'),:);
    trialEnd=log(strcmp(log.Event,'TrialEnd'),:);
    assert(isequal(trialStart.Trial,result.Trials.Trial,trialEnd.Trial));
    assert(isequal(trialStart.Block,result.Trials.Block,trialEnd.Block));
    assert(all(trialEnd.EventTimeS>trialStart.EventTimeS));
    assert(sum(strcmp(log.Event,'TargetOn'))==height(result.Trials));
    blockStart=log(strcmp(log.Event,'BlockStart'),:);
    blockEnd=log(strcmp(log.Event,'BlockEnd'),:);
    assert(isequal(blockStart.Block,(0:8)',blockEnd.Block));
    [found,lastTrial]=ismember(blockEnd.Trial,trialEnd.Trial);
    assert(all(found) && isequal(blockEnd.EventTimeS,trialEnd.EventTimeS(lastTrial)));
    assert(sum(strcmp(log.Event,'ShortBreakStart'))==5 && sum(strcmp(log.Event,'LongBreakStart'))==2);
    assert(sum(strcmp(log.Event,'SessionEnd'))==1);
    a=log(strcmp(log.Event,'ReturnArrival'),:);
    % Arrival pulses must be requested on entry, not 300 ms later at zeroing.
    assert(all(a.DetectedTimeS-a.EventTimeS<0.03));
else
    assert(sum(strcmp(log.Event,'SessionAbort'))==1 && ~any(strcmp(log.Event,'SessionEnd')));
end
end

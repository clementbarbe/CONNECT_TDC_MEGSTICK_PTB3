function test_triggers()
%TEST_TRIGGERS Fake ports only: pulse/reset/gap, both outputs and I/O errors.
root=setup_AMEDYST();
global S TaskTestIO TriggerTestIO
oldS=S; oldTask=TaskTestIO; oldTrigger=TriggerTestIO; oldPath=path; oldFolder=pwd;
cleanup=onCleanup(@()restore(oldS,oldTask,oldTrigger,oldPath,oldFolder)); %#ok<NASGU>
fixture=fullfile(root,'tests','fixtures','trigger_io');
addpath(fullfile(root,'tests','fixtures','task_io'),'-begin');
addpath(fixture,'-begin'); cd(fixture);
clear GetSecs WaitSecs OpenParPort WriteParPort CloseParPort IOPort
assert(strcmp(which('OpenParPort'),fullfile(fixture,'OpenParPort.m')));
[codes,catalog]=Common.PrepareEventCodes();
assert(height(catalog)==39 && numel(unique(catalog.Code))==39);
assert(all(catalog.Code>0 & catalog.Code<=255) && all(mod(catalog.Code,1)==0));
assert(codes.CursorOn~=codes.TargetOn && codes.SessionStart~=codes.TooSlow);
event={'Deviation',0,1,3,17,30,60,4,0,0,1,0};
for mode={'Off','Parallel','Arduino','Both'}
    S=struct('ParPort',mode{1}); TaskTestIO=struct('Time',100);
    TriggerTestIO=triggerFixtureState(); TriggerTestIO.WriteDelay=0.0001;
    Common.PrepareParPort();
    Common.SendParPortMessage('CursorOn',100,99,event);
    Common.SendParPortMessage('TargetOn',100,99,event);
    log=struct2table(S.TriggerLog,'AsArray',true);
    assert(all(log.Block==3 & log.Trial==17 & log.RotationDeg==30 & log.TargetDeg==60));
    assert(all(log.EventTimeS==1));
    if strcmp(mode{1},'Off')
        assert(all(~log.Sent) && all(strcmp(log.Status,'disabled')));
        assert(isempty(TriggerTestIO.ParallelWrites) && isempty(TriggerTestIO.ArduinoWrites));
    else
        assert(all(log.Sent) && all(strcmp(log.Status,'sent')));
        assert(all(log.WriteCallTimeS>=log.EventTimeS));
        assert(all(log.WriteReturnTimeS>=log.WriteCallTimeS));
        assert(all(log.ResetCallTimeS-log.WriteReturnTimeS>=codes.duration-1e-10));
        assert(all(log.DelayFromEventMs>=0));
        if ismember(mode{1},{'Parallel','Both'}), checkPulses(TriggerTestIO.ParallelWrites,codes); end
        if ismember(mode{1},{'Arduino','Both'}), checkPulses(TriggerTestIO.ArduinoWrites,codes); end
        if strcmp(mode{1},'Both')
            assert(height(log)==4 && isequal(log.Code,[codes.CursorOn;codes.CursorOn;codes.TargetOn;codes.TargetOn]));
        end
    end
    before=numel(S.TriggerLog);
    try
        Common.SendParPortMessage('Unknown',100,99,event);
        error('Test:ExpectedFailure','Unknown event should fail.');
    catch err, assert(strcmp(err.identifier,'MEG:TriggerEvent')); end
    assert(numel(S.TriggerLog)==before);
    Common.CloseTriggerPorts(); Common.CloseTriggerPorts();
    assert(~TriggerTestIO.ParallelOpen && ~TriggerTestIO.SerialOpen);
    assert(TriggerTestIO.Closed==double(ismember(mode{1},{'Parallel','Both'})));
end
% Failed high writes and failed resets are audited and retry a zero.
for fail={'FailHigh','FailResetOnce'}
    S=struct('ParPort','Parallel'); TaskTestIO=struct('Time',100);
    TriggerTestIO=triggerFixtureState(); Common.PrepareParPort();
    TriggerTestIO.(fail{1})=true;
    try
        Common.SendParPortMessage('TargetOn',100,99,event);
        error('Test:ExpectedFailure','Simulated I/O should fail.');
    catch err, assert(startsWith(err.identifier,'Test:Parallel')); end
    assert(~S.TriggerLog(end).Sent && strcmp(S.TriggerLog(end).Status,'error'));
    assert(TriggerTestIO.ParallelWrites(end,2)==0);
    Common.CloseTriggerPorts();
    assert(~TriggerTestIO.ParallelOpen);
end
% A failure opening the second output still closes the first output.
S=struct('ParPort','Both'); TaskTestIO=struct('Time',100);
TriggerTestIO=triggerFixtureState(); TriggerTestIO.FailSerialOpen=true;
try
    Common.PrepareParPort(); error('Test:ExpectedFailure','Serial open should fail.');
catch err, assert(strcmp(err.identifier,'MEG:TriggerConnection')); end
assert(~TriggerTestIO.ParallelOpen && TriggerTestIO.Closed==1);
disp('PASS: unique trigger map, parallel/Arduino/both, pulse timings, reset and error cleanup.');
end

function checkPulses(writes,codes)
p= find(writes(:,2)>0);
assert(isequal(writes(p,2),[codes.CursorOn;codes.TargetOn]));
assert(all(writes(p+1,2)==0));
assert(all(writes(p+1,1)-writes(p,1)>=codes.duration-1e-10));
assert(writes(p(2),1)-writes(p(1)+1,1)>=codes.gap-1e-10);
end

function restore(oldS,oldTask,oldTrigger,oldPath,oldFolder)
global S TaskTestIO TriggerTestIO
Common.CloseTriggerPorts();
S=oldS; TaskTestIO=oldTask; TriggerTestIO=oldTrigger;
cd(oldFolder); path(oldPath);
clear GetSecs WaitSecs OpenParPort WriteParPort CloseParPort IOPort
clear Common.OpenCOMArduinoPort
end

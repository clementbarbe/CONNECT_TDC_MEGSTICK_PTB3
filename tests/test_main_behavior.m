function test_main_behavior(outputMode)
if nargin<1, outputMode='Off'; end
%TEST_MAIN_BEHAVIOR Real launcher, main, task and file exports; simulated PTB.
root=setup_AMEDYST();
global S TaskTestIO TriggerTestIO prevX prevY newX newY
previousS=S; previousTrigger=TriggerTestIO; cursorState={prevX,prevY,newX,newY};
previousPath=path; previousFolder=pwd;
[~,id]=fileparts(tempname); id=['test_' id];
folder=fullfile(root,'data',id);
assert(~exist(folder,'dir'));
cleanup=onCleanup(@()restore(previousS,cursorState,previousPath,previousFolder,folder,previousTrigger)); %#ok<NASGU>
fixture=fullfile(root,'tests','fixtures','task_io');
addpath(fixture,'-begin'); cd(fixture);
if ~strcmp(outputMode,'Off')
    triggerFixture=fullfile(root,'tests','fixtures','trigger_io'); addpath(triggerFixture,'-begin');
    clear OpenParPort WriteParPort CloseParPort IOPort WaitSecs
    assert(strcmp(which('OpenParPort'),fullfile(triggerFixture,'OpenParPort.m')));
end
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices StartPTB
handles=AMEDYST_GUI();
assert(~isfield(handles,'popup_Scoring') && ~isfield(handles,'checkbox_ATAPT_display_feedback'));
assert(isfield(handles,'popup_TriggerOutput') && ~isfield(handles,'checkbox_ParPort'));
outputs={'Off','Parallel','Arduino','Both'};
set(handles.popup_TriggerOutput,'Value',find(strcmp(outputs,outputMode)));
set(handles.edit_SubjectID,'String',id);
set(handles.uipanel_CursorInput,'SelectedObject',handles.radiobutton_Mouse);
ADAPT.JoystickInputCallback('select',handles.uipanel_CursorInput,[]);
set(handles.uipanel_OperationMode,'SelectedObject',handles.radiobutton_FastDebug);
scenarioCount=2+double(ismember(outputMode,{'Parallel','Both'}));
for scenario=1:scenarioCount
    if ~strcmp(outputMode,'Off'), TriggerTestIO=triggerFixtureState(); end
    if scenario==3, TriggerTestIO.FailCode=24; end % Target displayed, write fails.
    TaskTestIO=struct('Time',0,'Mode','wait','Trial',0,'OutOnset',0, ...
        'ReturnOnset',0,'Target',[0 0],'ReturnFrom',[0 0],'Input',[0 0], ...
        'Peripheral',false,'ReturnInstruction',false, ...
        'EscapeDuringReturn',false,'FailDuringOut',scenario==2);
    if scenario==1
        AMEDYST_main(handles.pushbutton_MEG_Run,[]);
        assert(height(S.TaskData.Trials)==5 && S.RunNumber==1);
    else
        expected='Test:SimulatedInput';
        if scenario==3, expected='Test:ParallelWrite'; end
        try, AMEDYST_main(handles.pushbutton_MEG_Run,[]);
        catch err, assert(strcmp(err.identifier,expected)); end
        assert(S.RunNumber==scenario && strcmp(S.TaskData.SessionStatus,'error'));
        assert(strcmp(S.TaskData.ErrorIdentifier,expected));
    end
    assert(strcmp(get(handles.pushbutton_MEG_Run,'Enable'),'on'));
    saved=load([S.DataFile '.mat'],'S');
    assert(saved.S.BehaviorSchemaVersion==2 && saved.S.MEG.ProtocolVersion==3);
    assert(strcmp(saved.S.Task,'ADAPT'));
    assert(all(saved.S.TaskData.Trials.Points==0));
    assert(saved.S.TriggerMapVersion==1 && height(saved.S.TriggerCodebook)==39);
    assert(~saved.S.TriggerPorts.Parallel && ~saved.S.TriggerPorts.Arduino);
    log=saved.S.TaskData.TriggerLog;
    if scenario==3
        failed=strcmp(log.Event,'TargetOn');
        assert(sum(failed)==1 && ~log.Sent(failed) && strcmp(log.Status{failed},'error'));
        assert(all(log.Sent(~failed)) && any(strcmp(log.Event,'SessionError')));
        trial=saved.S.TaskData.Trials;
        assert(height(trial)==1 && isfinite(trial.TargetOnsetS));
        samples=saved.S.TaskData.SR.Data;
        assert(samples(trial.FrameStart,1)==trial.TargetOnsetS);
        assert(trial.FrameStop==trial.FrameStart && ~trial.ReturnComplete);
        assert(~TriggerTestIO.ParallelOpen && TriggerTestIO.ParallelWrites(end,2)==0);
    else
        assert(all(log.Sent==~strcmp(outputMode,'Off')));
    end
    assert(strcmp(saved.S.MEG.SessionType,'full') && ~isfield(saved.S.MEG,'Phase'));
    for suffix={'_behavior.csv','_summary.csv','_events.tsv','_SR.mat','_OUT.mat','_IN.mat','_triggers.tsv','_trigger_codes.tsv'}
        assert(exist([S.DataFile suffix{1}],'file')==2);
    end
    exported=readtable([S.DataFile '_behavior.csv']);
    assert(height(exported)==height(S.TaskData.Trials));
    assert(exist(fullfile(folder,'LastS.mat'),'file')==2);
end
files=dir(fullfile(folder,'*_session_CBA_run01.mat'));
assert(numel(files)==1);
first=load(fullfile(files.folder,files.name),'S');
assert(first.S.RunNumber==1 && height(first.S.TaskData.Trials)==5);
disp('PASS: main launcher, run numbering, MAT/CSV exports and error recovery.');
end

function restore(previousS,cursorState,previousPath,previousFolder,folder,previousTrigger)
global S TaskTestIO TriggerTestIO prevX prevY newX newY
fig=findall(0,'Tag','AMEDYST_GUI'); if ~isempty(fig), close(fig); end
Common.CloseTriggerPorts();
S=previousS; TaskTestIO=[]; TriggerTestIO=previousTrigger;
[prevX,prevY,newX,newY]=cursorState{:};
cd(previousFolder); path(previousPath);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices StartPTB
clear OpenParPort WriteParPort CloseParPort IOPort WaitSecs
clear Common.OpenCOMArduinoPort
if exist(folder,'dir'), rmdir(folder,'s'); end
end

function test_main_behavior()
%TEST_MAIN_BEHAVIOR Real launcher, main, task and file exports; simulated PTB.
root=setup_AMEDYST();
global S TaskTestIO prevX prevY newX newY
previousS=S; cursorState={prevX,prevY,newX,newY};
previousPath=path; previousFolder=pwd;
[~,id]=fileparts(tempname); id=['test_' id];
folder=fullfile(root,'data',id);
assert(~exist(folder,'dir'));
cleanup=onCleanup(@()restore(previousS,cursorState,previousPath,previousFolder,folder)); %#ok<NASGU>
fixture=fullfile(root,'tests','fixtures','task_io');
addpath(fixture,'-begin'); cd(fixture);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices StartPTB
handles=AMEDYST_GUI();
assert(~isfield(handles,'popup_Scoring') && ~isfield(handles,'checkbox_ATAPT_display_feedback'));
set(handles.edit_SubjectID,'String',id);
set(handles.uipanel_CursorInput,'SelectedObject',handles.radiobutton_Mouse);
ADAPT.JoystickInputCallback('select',handles.uipanel_CursorInput,[]);
set(handles.uipanel_OperationMode,'SelectedObject',handles.radiobutton_FastDebug);
for scenario=1:2
    TaskTestIO=struct('Time',0,'Mode','wait','Trial',0,'OutOnset',0, ...
        'ReturnOnset',0,'Target',[0 0],'ReturnFrom',[0 0],'Input',[0 0], ...
        'Peripheral',false,'ReturnInstruction',false, ...
        'EscapeDuringReturn',false,'FailDuringOut',scenario==2);
    if scenario==1
        AMEDYST_main(handles.pushbutton_MEG_Run,[]);
        assert(height(S.TaskData.Trials)==5 && S.RunNumber==1);
    else
        try, AMEDYST_main(handles.pushbutton_MEG_Run,[]);
        catch err, assert(strcmp(err.identifier,'Test:SimulatedInput')); end
        assert(S.RunNumber==2 && strcmp(S.TaskData.SessionStatus,'error'));
    end
    assert(strcmp(get(handles.pushbutton_MEG_Run,'Enable'),'on'));
    saved=load([S.DataFile '.mat'],'S');
    assert(saved.S.BehaviorSchemaVersion==2 && saved.S.MEG.ProtocolVersion==3);
    assert(strcmp(saved.S.Task,'ADAPT'));
    assert(all(saved.S.TaskData.Trials.Points==0));
    assert(strcmp(saved.S.MEG.SessionType,'full') && ~isfield(saved.S.MEG,'Phase'));
    for suffix={'_behavior.csv','_summary.csv','_events.tsv','_SR.mat','_OUT.mat','_IN.mat'}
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

function restore(previousS,cursorState,previousPath,previousFolder,folder)
global S TaskTestIO prevX prevY newX newY
fig=findall(0,'Tag','AMEDYST_GUI'); if ~isempty(fig), close(fig); end
S=previousS; TaskTestIO=[];
[prevX,prevY,newX,newY]=cursorState{:};
cd(previousFolder); path(previousPath);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices StartPTB
if exist(folder,'dir'), rmdir(folder,'s'); end
end

function test_task_behavior()
%TEST_TASK_BEHAVIOR Run the real task engine against deterministic fake I/O.
% Covers hits, misses, timing failures, no response, interrupted return and
% an exception during acquisition. No physical display, key or port is used.
root=setup_AMEDYST();
previousPath=path; previousFolder=pwd;
global S TaskTestIO prevX prevY newX newY
previousS=S;
previousCursor={prevX,prevY,newX,newY};
fixture=fullfile(root,'tests','fixtures','task_io');
cleanup=onCleanup(@()restoreEnvironment(previousS,previousCursor,previousPath,previousFolder)); %#ok<NASGU>
addpath(fixture,'-begin'); cd(fixture);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices
for scenario=1:4
    TaskTestIO=struct('Time',0,'Mode','wait','Trial',0,'OutOnset',0, ...
        'ReturnOnset',0,'Target',[0 0],'ReturnFrom',[0 0],'Input',[0 0], ...
        'Peripheral',false,'ReturnInstruction',false, ...
        'EscapeDuringReturn',scenario==2,'FailDuringOut',scenario==3);
    TaskTestIO.FullSession=scenario==4;
    S=struct('InputMethod','Mouse','OperationMode','FastDebug','Verbosity',0, ...
        'ParPort','Off','Environement','MEG');
    S.MEG=struct('Counterbalance',1);
    S.Parameters=GetParameters();
    S.Joystick.Center=[0 0];
    S.Joystick.RestHistory=struct('Block',{},'Trial',{},'Onset',{}, ...
        'Duration',{},'RawCenter',{},'SampleCount',{},'NormalizedRange',{});
    S.PTB=struct('wPtr',1,'wRect',[0 0 1000 1000],'FPS',140, ...
        'CenterH',500,'CenterV',500,'oldLevel',0);
    S=MEG.ApplyDisplayGeometry(S);
    S.xmin_ymin_xmax_ymax=[-30000 -30000 30000 30000];
    S.Task='ADAPT_Reward'; S.Feedback=true;
    prevX=0; prevY=0; newX=0; newY=0;
    if scenario==3
        try, ADAPT.Task(); error('Test:ExpectedFailure','Expected simulated error.');
        catch err, assert(strcmp(err.identifier,'Test:SimulatedInput')); end
        assert(strcmp(S.TaskData.SessionStatus,'error'));
        assert(height(S.TaskData.Trials)==1 && ~S.TaskData.Trials.ReturnComplete);
        assert(S.TaskData.SR.SampleCount>0);
        continue
    end
    result=ADAPT.Task(); t=result.Trials;
    if scenario==4
        assert(strcmp(result.SessionStatus,'complete') && height(t)==164);
        assert(all(t.ReturnComplete) && isequal(unique(t.Block)',0:8));
        assert(all(t.Points(t.ScoringEnabled==0)==0));
        scored=t.ScoringEnabled==1 & t.ValidTiming & t.HitTarget==1;
        assert(any(scored) && all(t.Points(scored)==4));
        assert(all(abs(t.AbsoluteErrorDeg(scored))<1e-6));
        assert(all(diff(cell2mat(result.RR.Data(:,2)))>=-1e-9));
        continue
    end
    assert(strcmp(result.SessionStatus,'interrupted'));
    if scenario==1
        assert(height(t)==5 && size(result.OutRecorder.Data,1)==5);
        assert(size(result.InRecorder.Data,1)==5);
        assert(isequal(t.Status,{'hit';'miss';'too_fast';'too_slow';'no_response'}));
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
end
disp('PASS: real task engine and recorders with simulated outcomes, returns and interruption.');

end

function restoreEnvironment(previousS,previousCursor,previousPath,previousFolder)
global S prevX prevY newX newY TaskTestIO
S=previousS;
[prevX,prevY,newX,newY]=previousCursor{:};
cd(previousFolder); path(previousPath);
clear Screen GetMouse SetMouse GetSecs KbCheck KbName GetKeyboardIndices
TaskTestIO=[];
end

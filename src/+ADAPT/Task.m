function TaskData = Task()
%TASK Complete MEG session, with one terminal outcome and one real return/attempt.
global S prevX prevY newX newY
[EP,parameters]=ADAPT.Planning();
[ER,RR,KL,SR,OutRecorder,InRecorder]=Common.PrepareRecorders(EP);
loggerCleanup=onCleanup(@stopLogger); %#ok<NASGU>
Cross=ADAPT.Prepare.Cross();
BigCircle=ADAPT.Prepare.BigCircle();
[Target,Center]=ADAPT.Prepare.Target();
Cursor=ADAPT.Prepare.Cursor();
Point=Cursor.CopyObject;
Point.diskCurrentColor=[255 255 0];
ringRadius=(BigCircle.diameter-BigCircle.thickness)/2;
trials=repmat(ADAPT.EmptyTrial(),0,1);
TaskData=struct('EP',EP,'Parameters',parameters,'TargetBigCirclePosition',ringRadius, ...
    'SessionStatus','interrupted','SchemaVersion',2);
StartTime=[]; StopTime=[]; EXIT=false; previousMovementEnd=NaN;
activeTrial=false; event=[];
try
    if strcmp(S.InputMethod,'Joystick')
        [newX,newY]=ADAPT.QueryJoystickData(Cursor.screenX,Cursor.screenY);
    else
        SetMouse(Cursor.Xorigin,Cursor.Yorigin,Cursor.wPtr);
        [newX,newY]=ADAPT.QueryMouseData(Cursor.wPtr,Cursor.Xorigin,Cursor.Yorigin,Cursor.screenY);
    end
    prevX=newX; prevY=newY; Cursor.Move(newX,newY);
    Cross.Draw; Screen('Flip',S.PTB.wPtr);
    StartTime=Common.StartTimeEvent();
    Common.SendParPortMessage('Task');
    % Trial zero identifies positioning before the first experimental attempt.
    first=find(cellfun(@(x)~isempty(x),EP.Data(:,5)),1);
    event=EP.Data(first,:); event{5}=0;
    [EXIT,StopTime,TaskData.InitialRecenter]=ADAPT.RecenterJoystick( ...
        Cursor,BigCircle,Cross,ER,RR,SR,StartTime,event);
    for evt=2:size(EP.Data,1)-1
        if EXIT, break; end
        event=EP.Data(evt,:);
        if strcmp(event{1},'PauseTime')
            nextBlock=EP.Data{evt+1,4};
            if ismember(nextBlock,[3 6]), Cross.currentColor=parameters.LongBreakColor;
            else, Cross.currentColor=parameters.ShortBreakColor; end
            onset=drawBreakFrame();
            ER.AddEvent([{'PauseTime',onset-StartTime,[]} event(4:end)]);
            logEvent('PauseTime',onset);
            while GetSecs-onset<event{3}
                drawBreakFrame();
                [EXIT,StopTime]=Common.Interrupt(ER,RR,StartTime);
                if EXIT, break; end
            end
            Cross.currentColor=Cross.baseColor;
            if ~EXIT
                nextEvent=EP.Data(evt+1,:); nextEvent{5}=0;
                [EXIT,StopTime]=ADAPT.RecenterJoystick( ...
                    Cursor,BigCircle,Cross,ER,RR,SR,StartTime,nextEvent);
            end
            continue
        end
        trial=ADAPT.EmptyTrial();
        trial.Block=event{4}; trial.Trial=event{5}; trial.RotationDeg=event{6};
        trial.TargetDeg=event{7}; trial.ScoringEnabled=event{9};
        trial.CursorVisible=event{11}; trial.Familiarisation=event{12};
        trial.Counterbalance=S.MEG.Counterbalance;
        trial.ScoreFeedbackVisible=false;
        trial.ScoringRule='none';
        trial.TrialOnsetS=drawFrame(event{6},false)-StartTime;
        ER.AddEvent([{event{1},trial.TrialOnsetS,[]} event(4:end)]);
        logEvent('Jitter',StartTime+trial.TrialOnsetS);
        Common.SendParPortMessage('Jitter');
        if isfinite(previousMovementEnd), deadline=previousMovementEnd+event{8};
        else, deadline=GetSecs+event{8}; end
        while GetSecs<deadline
            drawFrame(event{6},false);
            [EXIT,StopTime]=Common.Interrupt(ER,RR,StartTime);
            if EXIT, break; end
        end
        if EXIT, break; end
        Center.Move(0,0);
        holdStart=NaN;
        onset=GetSecs; logEvent('CenterHoldStart',onset);
        Common.SendParPortMessage('GoBack__Start');
        while true
            BigCircle.Draw; Cross.Draw; Center.Draw;
            raw=ADAPT.UpdateCursor(Cursor,event{6});
            Cursor.Draw;
            onset=flip(raw);
            if ADAPT.IsInside(Cursor,Center)
                if isnan(holdStart), holdStart=onset; end
                if onset-holdStart>=parameters.TimeSpentOnTargetToValidate, break; end
            else, holdStart=NaN; end
            [EXIT,StopTime]=Common.Interrupt(ER,RR,StartTime);
            if EXIT, break; end
        end
        if EXIT, break; end
        logEvent('CenterHoldValidated',onset);
        Common.SendParPortMessage('GoBack__TT');
        Target.Move(ringRadius,event{7});
        Target.frameCurrentColor=Target.frameBaseColor;
        BigCircle.Draw; Cross.Draw; Target.Draw; Center.Draw;
        raw=ADAPT.UpdateCursor(Cursor,event{6});
        onset=flip(raw);
        trial.TargetOnsetS=onset-StartTime;
        trial.FrameStart=SR.SampleCount;
        if isfinite(previousMovementEnd)
            trial.ActualIntertrialIntervalS=onset-previousMovementEnd;
        end
        trials(end+1,1)=trial; activeTrial=true;
        logEvent('Motor__Start',onset);
        Common.SendParPortMessage('Motor__Start');
        movement=ADAPT.NewMovement(onset);
        geometry=struct('CenterExitRadius',(Center.diameter+Cursor.diameter)/2, ...
            'RingRadius',ringRadius,'TargetXY',ringRadius*[cosd(event{7}) sind(event{7})], ...
            'HitRadius',(Target.diameter-Cursor.diameter)/2);
        while ~movement.Finished
            previousXY=[Cursor.X Cursor.Y];
            BigCircle.Draw; Cross.Draw; Target.Draw;
            if isnan(movement.DepartureTime), Center.Draw; end
            raw=ADAPT.UpdateCursor(Cursor,event{6});
            if Cursor.R<ringRadius && (event{11} || isnan(movement.DepartureTime))
                Cursor.Draw;
            end
            time=flip(raw);
            wasStarted=isfinite(movement.DepartureTime);
            movement=ADAPT.MovementStep(movement,previousXY,[Cursor.X Cursor.Y],time,geometry,parameters);
            if ~wasStarted && isfinite(movement.DepartureTime)
                trial.FrameMovement=SR.SampleCount;
                logEvent('Motor__RT',movement.DepartureTime);
                Common.SendParPortMessage('Motor__RT');
            end
            [EXIT,StopTime]=Common.Interrupt(ER,RR,StartTime);
            if EXIT, break; end
        end
        trial.MovementOnsetS=movement.DepartureTime-StartTime;
        trial.ReactionTimeMs=(movement.DepartureTime-onset)*1000;
        trial.FrameStop=SR.SampleCount;
        if EXIT
            trials(end)=trial; activeTrial=false; break
        end
        trial.MovementEndS=movement.EndTime-StartTime;
        trial.MovementTimeMs=(movement.EndTime-movement.DepartureTime)*1000;
        trial.EndpointXpx=movement.EndpointXY(1); trial.EndpointYpx=movement.EndpointXY(2);
        trial.EndpointMethod=movement.EndpointMethod;
        trial.Status=movement.Status; trial.HitTarget=double(movement.Hit);
        trial.ValidTiming=movement.ValidTiming;
        if all(isfinite(movement.EndpointXY)) && norm(movement.EndpointXY)>0
            [trial.AbsoluteErrorDeg,trial.SignedErrorDeg]=ADAPT.errorAngle( ...
                event{7},atan2d(movement.EndpointXY(2),movement.EndpointXY(1)));
        end
        if movement.ValidTiming
            if movement.Hit, name='Motor__TT'; else, name='Motor__TOut'; end
        else, name='Motor__TTOVER'; end
        logEvent(name,movement.EndTime);
        if ~movement.ValidTiming, trigger='Motor__TO';
        elseif movement.Hit, trigger='Motor__TT';
        else, trigger='Motor__TOut'; end
        Common.SendParPortMessage(trigger);
        previousMovementEnd=movement.EndTime;
        if isfinite(movement.DepartureTime) && all(isfinite(movement.EndpointXY))
            segment=SR.Data(trial.FrameStart:trial.FrameStop,1:3);
            segment=segment(segment(:,1)>trial.MovementOnsetS & segment(:,1)<trial.MovementEndS,:);
            segment=[trial.MovementOnsetS movement.DepartureXY; segment; ...
                trial.MovementEndS movement.EndpointXY];
            metrics=ADAPT.TrajectoryMetrics(segment,event{7});
            trial.AUCpx2=metrics.AUC; trial.SignedAUCpx2=metrics.SignedAUC;
            trial.PeakVelocityPxS=metrics.PeakVelocity;
        end
        metadata=[event{4} event{5} event{8} event{6} event{9} event{7}];
        OutRecorder.AddSample([metadata trial.FrameStart trial.FrameStop ...
            trial.ReactionTimeMs trial.MovementTimeMs trial.AbsoluteErrorDeg ...
            trial.Points ~trial.ValidTiming]);
        trials(end)=trial;
        % Return monitoring starts with the result, not after its display.
        initialRaw=raw;
        if strcmp(S.InputMethod,'Mouse'), initialRaw=[newX newY]; end
        options=struct('InitialRaw',initialRaw,'DrawFeedback',@drawFeedback, ...
            'FeedbackDuration',parameters.EndpointFeedbackDuration, ...
            'MinimumDuration',parameters.EndpointFeedbackDuration+parameters.PausePostMotor);
        [EXIT,StopTime,returned]=ADAPT.RecenterJoystick( ...
            Cursor,BigCircle,Cross,ER,RR,SR,StartTime,event,options);
        trial.ReturnOnsetS=returned.Onset;
        trial.ReturnMovementOnsetS=returned.MovementOnset;
        trial.ReturnArrivalS=returned.Arrival;
        trial.ReturnStableS=returned.StableAt;
        trial.ReturnReactionTimeMs=returned.ReactionTime*1000;
        trial.ReturnTravelTimeMs=returned.TravelTime*1000;
        trial.ReturnStabilizationTimeMs=returned.StabilizationTime*1000;
        trial.ReturnTotalTimeMs=returned.TotalTime*1000;
        trial.ReturnFrameStart=returned.FrameStart; trial.ReturnFrameStop=returned.FrameStop;
        trial.ReturnRequired=returned.Required; trial.ReturnComplete=returned.Complete;
        trial.ZeroX=returned.Center(1); trial.ZeroY=returned.Center(2);
        trials(end)=trial; activeTrial=false;
        InRecorder.AddSample([metadata returned.FrameStart returned.FrameStop ...
            trial.ReturnReactionTimeMs trial.ReturnTravelTimeMs ...
            trial.ReturnStabilizationTimeMs trial.ReturnTotalTimeMs ...
            trial.ReturnRequired trial.ReturnComplete]);
    end
    if ~EXIT
        StopTime=GetSecs;
        ER.AddStopTime('StopTime',StopTime-StartTime);
        RR.AddStopTime('StopTime',StopTime-StartTime);
        TaskData.SessionStatus='complete';
    end
    TaskData=finish(TaskData);
catch err
    if activeTrial, trials(end)=trial; end
    TaskData.SessionStatus='error';
    TaskData.ErrorIdentifier=err.identifier; TaskData.ErrorMessage=err.message;
    if ~isempty(StartTime)
        StopTime=GetSecs;
        ER.AddStopTime('StopTime',StopTime-StartTime);
        RR.AddStopTime('StopTime',StopTime-StartTime);
    end
    TaskData=finish(TaskData);
    S.TaskData=TaskData; % caller saves partial data before reporting the error
    rethrow(err);
end

    function time=flip(rawAxes)
        Screen('DrawingFinished',S.PTB.wPtr);
        time=Screen('Flip',S.PTB.wPtr);
        ADAPT.RecordSample(SR,time-StartTime,Cursor,rawAxes);
    end
    function time=drawFrame(deviation,showCursor)
        BigCircle.Draw; Cross.Draw;
        rawAxes=ADAPT.UpdateCursor(Cursor,deviation);
        if showCursor, Cursor.Draw; end
        time=flip(rawAxes);
    end
    function time=drawBreakFrame()
        % The break type comes from the block transition, not its duration:
        % accelerated long breaks remain blue even when they last 15 s.
        Cross.Draw;
        rawAxes=ADAPT.UpdateCursor(Cursor,0);
        time=flip(rawAxes);
    end
    function logEvent(name,time)
        RR.AddEvent([{[name '__' event{1}],time-StartTime,[]} event(4:end)]);
    end
    function drawFeedback()
        if trial.ValidTiming && trial.HitTarget
            Target.frameCurrentColor=[0 255 0];
        else, Target.frameCurrentColor=[255 0 0]; end
        Target.Draw;
        if trial.ValidTiming
            Point.Move(trial.EndpointXpx,trial.EndpointYpx); Point.Draw;
            text='';
        elseif strcmp(trial.Status,'too_fast'), text='Trop rapide';
        else, text='Trop lent'; end
        if ~isempty(text)
            DrawFormattedText(S.PTB.wPtr,text,'center','center',S.Parameters.Text.Color);
        end
    end
    function output=finish(output)
        SR.ClearEmptySamples; OutRecorder.ClearEmptySamples; InRecorder.ClearEmptySamples;
        ER.ClearEmptyEvents; RR.ClearEmptyEvents;
        ER.ComputeDurations; RR.ComputeDurations; ER.MakeBlocks;
        try
            KL.GetQueue; KL.Stop; KL.ClearEmptyEvents;
            if ~isempty(KL.Data)
                KL.ScaleTime(StartTime); KL.ComputeDurations;
            else
                KL.KbEvents=[KL.Header(:) cell(numel(KL.Header),1)];
            end
        catch loggerError
            warning('MEG:LoggerFinalize','%s',loggerError.message);
        end
        output.ER=ER; output.RR=RR; output.KL=KL; output.SR=SR;
        output.OutRecorder=OutRecorder; output.InRecorder=InRecorder;
        output.Trials=struct2table(trials,'AsArray',true);
        output.StartTime=StartTime; output.StopTime=StopTime;
    end
    function stopLogger()
        try, KL.Stop; catch, end
    end
end

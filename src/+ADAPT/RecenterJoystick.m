function [EXIT, StopTime, result] = RecenterJoystick(Cursor, BigCircle, Cross, ER, RR, SR, StartTime, event, options)
%RECENTERJOYSTICK Active return and held zero, monitored during result display.
global S prevX prevY newX newY
if nargin<9, options=struct; end
rest = S.Parameters.ADAPT.Joystick.Rest;
referenceCenter = S.Joystick.Center;
limits = S.xmin_ymin_xmax_ymax;
isJoystick = strcmp(S.InputMethod,'Joystick');
if ~isJoystick
    referenceCenter = [0 0];
    limits = [-1 -1 1 1]*Cursor.screenY/2;
end
state = [];
EXIT = false; StopTime = [];
result = struct('Onset',NaN,'MovementOnset',NaN,'Arrival',NaN, ...
    'StableAt',NaN,'ReactionTime',NaN,'TravelTime',NaN, ...
    'StabilizationTime',NaN,'TotalTime',NaN,'Required',NaN, ...
    'Complete',false,'FrameStart',SR.SampleCount+1,'FrameStop',NaN, ...
    'Center',[NaN NaN]);
oldTextSize = Screen('TextSize',S.PTB.wPtr,max(18,round(Cursor.screenY*0.035)));
restoreText = onCleanup(@() Screen('TextSize',S.PTB.wPtr,oldTextSize)); %#ok<NASGU>
feedbackDuration = 0;
if isfield(options,'FeedbackDuration'), feedbackDuration=options.FeedbackDuration; end
minimumDuration=feedbackDuration;
if isfield(options,'MinimumDuration'), minimumDuration=options.MinimumDuration; end
reportedMovement=false; reportedArrival=false; reportedZero=false;
while true
    [EXIT, StopTime] = Common.Interrupt(ER,RR,StartTime);
    if EXIT, break; end
    raw = ADAPT.UpdateCursor(Cursor,event{6});
    if ~isJoystick, raw=[newX newY]; end
    BigCircle.Draw; Cross.Draw;
    if isfield(options,'DrawFeedback') && ...
            (isempty(state) || GetSecs-state.Onset<feedbackDuration)
        options.DrawFeedback();
    end
    if ~isempty(state) && state.InZone
        message = 'Restez aussi immobile que possible';
    else
        message = 'Revenez au point de depart';
    end
    DrawFormattedText(S.PTB.wPtr,message,'center',Cursor.screenY*0.80,[255 255 255]);
    Screen('DrawingFinished',S.PTB.wPtr);
    flipOnset = Screen('Flip',S.PTB.wPtr);
    initialRaw = raw;
    if isfield(options,'InitialRaw'), initialRaw=options.InitialRaw; end
    wasComplete = ~isempty(state) && state.Complete;
    state = ADAPT.ReturnStep(state,raw,flipOnset,limits,rest,referenceCenter,initialRaw);
    axesForRecord = raw;
    if ~isJoystick, axesForRecord=[]; end
    ADAPT.RecordSample(SR,flipOnset-StartTime,Cursor,axesForRecord);
    if isnan(result.Onset)
        result.Onset=state.Onset-StartTime;
        logEvent('JoystickReturn',state.Onset,[]);
    end
    if isfinite(state.MovementOnset) && ~reportedMovement
        logEvent('JoystickReturnMovement',state.MovementOnset,[]);
        reportedMovement=true;
    end
    if state.Complete && ~reportedArrival
        logEvent('JoystickReturnArrival',state.Arrival,[]);
        reportedArrival=true;
    end
    if state.Complete && ~wasComplete
        if isJoystick
            S.Joystick.Center=state.Center;
            [newX,newY] = ADAPT.JoystickPosition(raw,state.Center, ...
                limits,Cursor.screenY,S.Parameters.ADAPT.Joystick);
        else
            SetMouse(Cursor.Xorigin,Cursor.Yorigin,Cursor.wPtr);
            newX=0; newY=0;
        end
        prevX=newX; prevY=newY; Cursor.Move(0,0);
        logEvent('JoystickZero',state.StableAt,0);
        reportedZero=true;
        entry=struct('Block',event{4},'Trial',event{5}, ...
            'Onset',result.Onset,'Duration',state.StableAt-state.Onset, ...
            'RawCenter',state.Center,'SampleCount',numel(state.Times), ...
            'NormalizedRange',state.Spread);
        if isJoystick, S.Joystick.RestHistory(end+1)=entry; end
    end
    if reportedZero && flipOnset-state.Onset>=minimumDuration, break; end
end
result.FrameStop=SR.SampleCount;
if isempty(state), return; end
result.Required=state.Required;
result.Complete=state.Complete;
result.MovementOnset=state.MovementOnset-StartTime;
result.Arrival=state.Arrival-StartTime;
result.StableAt=state.StableAt-StartTime;
result.ReactionTime=state.MovementOnset-state.Onset;
result.TravelTime=state.Arrival-state.MovementOnset;
result.StabilizationTime=state.StableAt-state.Arrival;
result.TotalTime=state.StableAt-state.Onset;
result.Center=state.Center;
if ~state.Required
    result.MovementOnset=NaN; result.ReactionTime=NaN; result.TravelTime=NaN;
end
    function logEvent(name,time,duration)
        RR.AddEvent([{[name '__' event{1}],time-StartTime,duration} event(4:end)]);
    end
end

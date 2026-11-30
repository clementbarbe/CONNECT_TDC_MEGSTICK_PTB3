function state = ReturnStep(state,raw,time,limits,settings,referenceCenter,initialRaw)
%RETURNSTEP Measure a return in the calibrated INPUT frame, before rotation.
% Reaction: first inward displacement of 2% travel after the return cue.
% Arrival: start of the final uninterrupted stay in the tolerated start zone.
if isempty(state)
    initial = ADAPT.NormalizeJoystickAxes(initialRaw,referenceCenter,limits);
    hardware = ADAPT.NormalizeJoystickAxes(initialRaw,[0 0],limits);
    required = norm(initial)>settings.ReturnRadius || norm(hardware)>settings.MaxCenterRadius;
    distanceToZone=max(norm(initial)-settings.ReturnRadius, ...
        norm(hardware)-settings.MaxCenterRadius);
    threshold=min(settings.MovementThreshold,max(eps,distanceToZone/2));
    state = struct('Onset',time,'Initial',initial,'MovementOnset',NaN, ...
        'Arrival',NaN,'StableAt',NaN,'Center',[NaN NaN], ...
        'Spread',[NaN NaN],'Required',required,'Threshold',threshold,'Samples',zeros(0,2), ...
        'Times',zeros(0,1),'InZone',false,'Complete',false);
end
if state.Complete, return; end
position = ADAPT.NormalizeJoystickAxes(raw,referenceCenter,limits);
if state.Required && isnan(state.MovementOnset) && ...
        norm(state.Initial)-norm(position)>=state.Threshold
    state.MovementOnset = time;
end
state.Samples(end+1,:) = raw;
state.Times(end+1,1) = time;
first = find(state.Times>=time-settings.StableDuration,1);
first = max(1,first-1);
state.Samples = state.Samples(first:end,:);
state.Times = state.Times(first:end);
[center,stable,spread,inZone] = ADAPT.JoystickRestCenter( ...
    state.Samples,state.Times,limits,settings,referenceCenter);
if inZone && ~state.InZone, state.Arrival=time; end
if ~inZone
    state.Arrival = NaN;
    state.Samples = zeros(0,2);
    state.Times = zeros(0,1);
end
state.InZone = inZone;
if stable
    state.Complete = true;
    state.StableAt = time;
    state.Center = center;
    state.Spread = spread;
end
end

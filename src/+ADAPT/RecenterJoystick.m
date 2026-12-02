function [EXIT, StopTime, result] = RecenterJoystick(Cursor, BigCircle, Cross, ER, RR, SR, StartTime, event, ...
    options)
    % RECENTERJOYSTICK Suit le retour actif et valide le maintien au centre.
    % Les temps du resultat sont en secondes, relatifs à StartTime.

    global S prevX prevY newX newY
    if nargin < 9
        options = struct;
    end

    rest = S.Parameters.ADAPT.Joystick.Rest;
    referenceCenter = S.Joystick.Center;
    limits = S.xmin_ymin_xmax_ymax;
    isJoystick = strcmp(S.InputMethod, 'Joystick');
    if ~isJoystick
        referenceCenter = [0 0];
        limits = [-1 -1 1 1] * Cursor.screenY / 2;
    end

    state = [];
    EXIT = false;
    StopTime = [];
    result = struct('Onset', NaN, 'MovementOnset', NaN, 'Arrival', NaN, ...
        'StableAt', NaN, 'ReactionTime', NaN, 'TravelTime', NaN, ...
        'StabilizationTime', NaN, 'TotalTime', NaN, 'Required', NaN, ...
        'Complete', false, 'FrameStart', SR.SampleCount + 1, 'FrameStop', NaN, ...
        'Center', [NaN NaN]);
    feedbackDuration = 0;
    if isfield(options, 'FeedbackDuration')
        feedbackDuration = options.FeedbackDuration;
    end

    minimumDuration = feedbackDuration;
    if isfield(options, 'MinimumDuration')
        minimumDuration = options.MinimumDuration;
    end

    reportedMovement = false;
    reportedZero = false;
    deferStop = isfield(options, 'DeferStop') && options.DeferStop;

    % Dessine le retour et échantillonne la position à chaque image.
    while true
        [EXIT, StopTime] = Common.Interrupt(ER, RR, StartTime, deferStop);
        if EXIT
            break;
        end

        raw = ADAPT.UpdateCursor(Cursor, event{6});
        if ~isJoystick
            raw = [newX newY];
        end

        BigCircle.Draw;
        Cross.Draw;
        visible = {};
        frameEvents = {};
        if isempty(state)
            frameEvents = {'ReturnStart'};
        end

        if isfield(options, 'DrawFeedback') && ...
                (isempty(state) || GetSecs - state.Onset < feedbackDuration)
            visible = options.DrawFeedback();
        end

        axesForRecord = raw;
        if ~isJoystick
            axesForRecord = [];
        end

        flipOnset = Common.PresentFrame(SR, RR, Cursor, axesForRecord, StartTime, event, frameEvents, visible);
        initialRaw = raw;
        if isfield(options, 'InitialRaw')
            initialRaw = options.InitialRaw;
        end

        wasComplete = ~isempty(state) && state.Complete;
        wasInZone = ~isempty(state) && state.InZone;

        % Détecte les départs, entrées dans la zone et sorties de zone.
        state = ADAPT.ReturnStep(state, raw, flipOnset, limits, rest, referenceCenter, initialRaw);
        if isnan(result.Onset)
            result.Onset = state.Onset - StartTime;
        end

        if isfinite(state.MovementOnset) && ~reportedMovement
            logEvent('ReturnMovementStart', state.MovementOnset, []);
            reportedMovement = true;
        end

        if state.InZone && ~wasInZone
            logEvent('ReturnArrival', flipOnset, []);
        elseif ~state.InZone && wasInZone
            logEvent('ReturnZoneExit', flipOnset, []);
        end

        % Applique le nouveau zéro une fois le maintien validé.
        if state.Complete && ~wasComplete
            if isJoystick
                S.Joystick.Center = state.Center;
                [newX, newY] = ADAPT.JoystickPosition(raw, state.Center, ...
                    limits, Cursor.screenY, S.Parameters.ADAPT.Joystick);
            else
                SetMouse(Cursor.Xorigin, Cursor.Yorigin, Cursor.wPtr);
                newX = 0;
                newY = 0;
            end

            prevX = newX;
            prevY = newY;
            Cursor.Move(0, 0);
            logEvent('Recentered', state.StableAt, 0);
            reportedZero = true;
            entry = struct('Block', event{4}, 'Trial', event{5}, ...
                'Onset', result.Onset, 'Duration', state.StableAt - state.Onset, ...
                'RawCenter', state.Center, 'SampleCount', numel(state.Times), ...
                'NormalizedRange', state.Spread);
            if isJoystick
                S.Joystick.RestHistory(end + 1) = entry;
            end
        end

        if reportedZero && flipOnset - state.Onset >= minimumDuration
            break;
        end
    end

    % Mesures du retour ; les événements absents restent à NaN.
    result.FrameStop = SR.SampleCount;
    if isempty(state)
        return;
    end

    result.Required = state.Required;
    result.Complete = state.Complete;
    result.MovementOnset = state.MovementOnset - StartTime;
    result.Arrival = state.Arrival - StartTime;
    result.StableAt = state.StableAt - StartTime;
    result.ReactionTime = state.MovementOnset - state.Onset;
    result.TravelTime = state.Arrival - state.MovementOnset;
    result.StabilizationTime = state.StableAt - state.Arrival;
    result.TotalTime = state.StableAt - state.Onset;
    result.Center = state.Center;
    if ~state.Required
        result.MovementOnset = NaN;
        result.ReactionTime = NaN;
        result.TravelTime = NaN;
    end

    function logEvent(name, time, duration)
        % Associe le marqueur à l'essai courant et demande son trigger.
        Common.RecordEvent(RR, name, time, StartTime, event, duration);
    end

end

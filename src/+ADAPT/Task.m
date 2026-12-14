function TaskData = Task()
    % TASK Execute la session, mesure les essais et sauvegarde les données partielles.
    % Les temps comportementaux sont relatifs au trigger de départ.

    global S prevX prevY newX newY

    % Planning, enregistreurs et objets graphiques.
    [EP, parameters] = ADAPT.Planning();
    [ER, RR, KL, SR, OutRecorder, InRecorder] = Common.PrepareRecorders(EP);
    loggerCleanup = onCleanup(@stopLogger); %#ok<NASGU>
    Cross = ADAPT.Prepare.Cross();
    BigCircle = ADAPT.Prepare.BigCircle();
    [Target, Center] = ADAPT.Prepare.Target();
    Cursor = ADAPT.Prepare.Cursor();
    Point = Cursor.CopyObject;
    Point.diskCurrentColor = [255 255 0];
    ringRadius = (BigCircle.diameter - BigCircle.thickness) / 2;
    trials = repmat(ADAPT.EmptyTrial(), 0, 1);
    TaskData = struct('EP', EP, 'Parameters', parameters, 'TargetBigCirclePosition', ringRadius, ...
        'SessionStatus', 'interrupted', 'SchemaVersion', 2);
    StartTime = [];
    StopTime = [];
    EXIT = false;
    previousMovementEnd = NaN;
    activeTrial = false;
    trialActive = false;
    blockActive = false;
    targetPending = false;
    event = [];
    if isfield(S, 'TriggerVisualState')
        S = rmfield(S, 'TriggerVisualState');
    end

    try
        if strcmp(S.InputMethod, 'Joystick')
            [newX, newY] = ADAPT.QueryJoystickData(Cursor.screenX, Cursor.screenY);
        else
            SetMouse(Cursor.Xorigin, Cursor.Yorigin, Cursor.wPtr);
            [newX, newY] = ADAPT.QueryMouseData(Cursor.wPtr, Cursor.Xorigin, Cursor.Yorigin, Cursor.screenY);
        end

        prevX = newX;
        prevY = newY;
        Cursor.Move(newX, newY);
        Cross.Draw;
        Screen('Flip', S.PTB.wPtr);

        % Synchronisation et positionnement initial.
        StartTime = Common.StartTimeEvent();
        Common.RecordEvent(RR, 'SessionStart', StartTime, StartTime, []);
        % Trial zero identifies positioning before the first experimental attempt.
        first = find(cellfun(@(x)~isempty(x), EP.Data(:, 5)), 1);
        event = EP.Data(first, :);
        event{5} = 0;
        [EXIT, StopTime, TaskData.InitialRecenter] = ADAPT.RecenterJoystick( ...
            Cursor, BigCircle, Cross, ER, RR, SR, StartTime, event, struct('DeferStop', true));
        for evt = 2:size(EP.Data, 1) - 1
            if EXIT
                break;
            end

            event = EP.Data(evt, :);

            % Pause entre blocs : croix seule, puis recalage.
            if strcmp(event{1}, 'PauseTime')
                nextEvent = EP.Data(evt + 1, :);
                nextBlock = nextEvent{4};
                event(4:end) = nextEvent(4:end);
                event{5} = 0;
                event{7} = NaN;
                if ismember(nextBlock, [3 6])
                    Cross.currentColor = parameters.LongBreakColor;
                    breakName = 'LongBreakStart';
                else
                    Cross.currentColor = parameters.ShortBreakColor;
                    breakName = 'ShortBreakStart';
                end

                onset = drawBreakFrame({breakName});
                ER.AddEvent([{'PauseTime', onset - StartTime, []} event(4:end)]);
                while GetSecs - onset < event{3}
                    drawBreakFrame();
                    [EXIT, StopTime] = Common.Interrupt(ER, RR, StartTime, true);
                    if EXIT
                        break;
                    end
                end

                logEvent('BreakEnd', GetSecs);
                Cross.currentColor = Cross.baseColor;
                if ~EXIT
                    nextEvent = EP.Data(evt + 1, :);
                    nextEvent{5} = 0;
                    [EXIT, StopTime] = ADAPT.RecenterJoystick( ...
                        Cursor, BigCircle, Cross, ER, RR, SR, StartTime, nextEvent, struct('DeferStop', true));
                end

                continue
            end

            % Conditions de l'essai et intervalle avant la cible.
            trial = ADAPT.EmptyTrial();
            trial.Block = event{4};
            trial.Trial = event{5};
            trial.RotationDeg = event{6};
            trial.TargetDeg = event{7};
            trial.ScoringEnabled = event{9};
            trial.CursorVisible = event{11};
            trial.Familiarisation = event{12};
            trial.Counterbalance = S.MEG.Counterbalance;
            trial.ScoreFeedbackVisible = false;
            trial.ScoringRule = 'none';
            events = {'TrialStart'};
            if ~blockActive
                events = [{'BlockStart'} events];
            end

            blockActive = true;
            trialActive = true;
            trial.TrialOnsetS = drawFrame(event{6}, false, events) - StartTime;
            ER.AddEvent([{event{1}, trial.TrialOnsetS, []} event(4:end)]);
            if isfinite(previousMovementEnd)
                deadline = previousMovementEnd + event{8};
            else
                deadline = StartTime + trial.TrialOnsetS + event{8};
            end

            while GetSecs < deadline
                drawFrame(event{6}, false);
                [EXIT, StopTime] = Common.Interrupt(ER, RR, StartTime, true);
                if EXIT
                    break;
                end
            end

            if EXIT
                break;
            end

            % Maintien central avant l'apparition de la cible.
            Center.Move(0, 0);
            holdStart = NaN;
            firstHoldFrame = true;
            while true
                BigCircle.Draw;
                Cross.Draw;
                Center.Draw;
                raw = ADAPT.UpdateCursor(Cursor, event{6});
                Cursor.Draw;
                events = {};
                if firstHoldFrame
                    events = {'CenterHoldStart'};
                    firstHoldFrame = false;
                end

                onset = flip(raw, events, {'Center', 'Cursor'});
                if ADAPT.IsInside(Cursor, Center)
                    if isnan(holdStart)
                        holdStart = onset;
                    end

                    if onset - holdStart >= parameters.TimeSpentOnTargetToValidate
                        break;
                    end
                else
                    holdStart = NaN;
                end

                [EXIT, StopTime] = Common.Interrupt(ER, RR, StartTime, true);
                if EXIT
                    break;
                end
            end

            if EXIT
                break;
            end

            logEvent('CenterHoldValidated', onset);

            % Apparition de la cible et origine des temps de reaction.
            Target.Move(ringRadius, event{7});
            Target.frameCurrentColor = Target.frameBaseColor;
            BigCircle.Draw;
            Cross.Draw;
            Target.Draw;
            Center.Draw;
            raw = ADAPT.UpdateCursor(Cursor, event{6});
            Cursor.Draw;
            targetPending = true;
            onset = flip(raw, {}, {'Center', 'Cursor', 'Target'});
            targetPending = false;
            trial.TargetOnsetS = onset - StartTime;
            trial.FrameStart = SR.SampleCount;
            if isfinite(previousMovementEnd)
                trial.ActualIntertrialIntervalS = onset - previousMovementEnd;
            end

            trials(end + 1, 1) = trial;
            activeTrial = true;

            % Suivi du mouvement jusqu'à une issue terminale.
            movement = ADAPT.NewMovement(onset);
            geometry = struct('CenterExitRadius', (Center.diameter + Cursor.diameter) / 2, ...
                'RingRadius', ringRadius, 'TargetXY', ringRadius * [cosd(event{7}) sind(event{7})], ...
                'HitRadius', (Target.diameter - Cursor.diameter) / 2);
            while ~movement.Finished
                previousXY = [Cursor.X Cursor.Y];
                BigCircle.Draw;
                Cross.Draw;
                Target.Draw;
                visible = {'Target'};
                if isnan(movement.DepartureTime)
                    Center.Draw;
                    visible{end + 1} = 'Center';
                end

                raw = ADAPT.UpdateCursor(Cursor, event{6});
                if Cursor.R < ringRadius && (event{11} || isnan(movement.DepartureTime))
                    Cursor.Draw;
                    visible{end + 1} = 'Cursor';
                end

                time = flip(raw, {}, visible);
                wasStarted = isfinite(movement.DepartureTime);
                movement = ADAPT.MovementStep(movement, previousXY, [Cursor.X Cursor.Y], time, geometry, ...
                    parameters);
                if ~wasStarted && isfinite(movement.DepartureTime)
                    trial.FrameMovement = SR.SampleCount;
                    logEvent('MovementStart', movement.DepartureTime);
                end

                [EXIT, StopTime] = Common.Interrupt(ER, RR, StartTime, true);
                if EXIT
                    break;
                end
            end

            trial.MovementOnsetS = movement.DepartureTime - StartTime;
            trial.ReactionTimeMs = (movement.DepartureTime - onset) * 1000;
            trial.FrameStop = SR.SampleCount;
            if EXIT
                trials(end) = trial;
                activeTrial = false;
                break
            end

            % Resultat, erreur angulaire et marqueurs du mouvement.
            trial.MovementEndS = movement.EndTime - StartTime;
            trial.MovementTimeMs = (movement.EndTime - movement.DepartureTime) * 1000;
            trial.EndpointXpx = movement.EndpointXY(1);
            trial.EndpointYpx = movement.EndpointXY(2);
            trial.EndpointMethod = movement.EndpointMethod;
            trial.Status = movement.Status;
            trial.HitTarget = double(movement.Hit);
            trial.ValidTiming = movement.ValidTiming;
            if all(isfinite(movement.EndpointXY)) && norm(movement.EndpointXY) > 0
                [trial.AbsoluteErrorDeg, trial.SignedErrorDeg] = ADAPT.errorAngle( ...
                    event{7}, atan2d(movement.EndpointXY(2), movement.EndpointXY(1)));
            end

            if strcmp(movement.EndpointMethod, 'target_entry')
                logEvent('TargetEntry', movement.EndTime);
            elseif strcmp(movement.EndpointMethod, 'ring_crossing')
                logEvent('RingCrossing', movement.EndTime);
            end

            if isfinite(movement.DepartureTime)
                logEvent('MovementEnd', movement.EndTime);
            end

            switch movement.Status
                case 'hit'
                    name = 'Hit';
                case 'miss'
                    name = 'Miss';
                case 'too_fast'
                    name = 'TooFast';
                case 'too_slow'
                    name = 'TooSlow';
                case 'no_response'
                    name = 'NoResponse';
            end

            logEvent(name, movement.EndTime);
            previousMovementEnd = movement.EndTime;
            if isfinite(movement.DepartureTime) && all(isfinite(movement.EndpointXY))
                segment = SR.Data(trial.FrameStart:trial.FrameStop, 1:3);
                segment = segment(segment(:, 1) > trial.MovementOnsetS & segment(:, 1) < trial.MovementEndS, :);
                segment = [trial.MovementOnsetS movement.DepartureXY; segment; ...
                    trial.MovementEndS movement.EndpointXY];
                metrics = ADAPT.TrajectoryMetrics(segment, event{7});
                trial.AUCpx2 = metrics.AUC;
                trial.SignedAUCpx2 = metrics.SignedAUC;
                trial.PeakVelocityPxS = metrics.PeakVelocity;
            end

            % Sauvegarde du mouvement, puis suivi du retour.
            metadata = [event{4} event{5} event{8} event{6} event{9} event{7}];
            OutRecorder.AddSample([metadata trial.FrameStart trial.FrameStop ...
                trial.ReactionTimeMs trial.MovementTimeMs trial.AbsoluteErrorDeg ...
                trial.Points ~trial.ValidTiming]);
            trials(end) = trial;
            % Return monitoring starts with the result, not after its display.
            initialRaw = raw;
            if strcmp(S.InputMethod, 'Mouse')
                initialRaw = [newX newY];
            end

            options = struct('InitialRaw', initialRaw, 'DrawFeedback', @drawFeedback, ...
                'FeedbackDuration', parameters.EndpointFeedbackDuration, ...
                'MinimumDuration', parameters.EndpointFeedbackDuration + parameters.PausePostMotor, ...
                'DeferStop', true);
            [EXIT, StopTime, returned] = ADAPT.RecenterJoystick( ...
                Cursor, BigCircle, Cross, ER, RR, SR, StartTime, event, options);
            trial.ReturnOnsetS = returned.Onset;
            trial.ReturnMovementOnsetS = returned.MovementOnset;
            trial.ReturnArrivalS = returned.Arrival;
            trial.ReturnStableS = returned.StableAt;
            trial.ReturnReactionTimeMs = returned.ReactionTime * 1000;
            trial.ReturnTravelTimeMs = returned.TravelTime * 1000;
            trial.ReturnStabilizationTimeMs = returned.StabilizationTime * 1000;
            trial.ReturnTotalTimeMs = returned.TotalTime * 1000;
            trial.ReturnFrameStart = returned.FrameStart;
            trial.ReturnFrameStop = returned.FrameStop;
            trial.ReturnRequired = returned.Required;
            trial.ReturnComplete = returned.Complete;
            trial.ZeroX = returned.Center(1);
            trial.ZeroY = returned.Center(2);
            trials(end) = trial;
            activeTrial = false;
            InRecorder.AddSample([metadata returned.FrameStart returned.FrameStop ...
                trial.ReturnReactionTimeMs trial.ReturnTravelTimeMs ...
                trial.ReturnStabilizationTimeMs trial.ReturnTotalTimeMs ...
                trial.ReturnRequired trial.ReturnComplete]);
            if ~EXIT
                trialEndTime = GetSecs;
                logEvent('TrialEnd', trialEndTime);
                trialActive = false;
                nextEvent = EP.Data(evt + 1, :);
                if strcmp(nextEvent{1}, 'StopTime') || strcmp(nextEvent{1}, 'PauseTime') || ...
                        nextEvent{4} ~= event{4}
                    logEvent('BlockEnd', trialEndTime);
                    blockActive = false;
                end
            end
        end

        % Fin normale ou interruption de la session.
        if EXIT
            TaskData.AbortRequestedAtS = StopTime - StartTime;
            if trialActive
                logEvent('TrialAbort', StopTime);
                trialActive = false;
            end

            if blockActive
                logEvent('BlockEnd', StopTime);
                blockActive = false;
            end

            Common.RecordEvent(RR, 'SessionAbort', StopTime, StartTime, []);
        else
            Common.RecordEvent(RR, 'SessionEnd', GetSecs, StartTime, []);
            TaskData.SessionStatus = 'complete';
        end

        StopTime = GetSecs;
        ER.AddStopTime('StopTime', StopTime - StartTime);
        RR.AddStopTime('StopTime', StopTime - StartTime);
        TaskData = finish(TaskData);

        % Recuperation des données déjà acquises en cas d'erreur.
    catch err
        if targetPending && isfield(S, 'LastPresentedFrame')
            frame = S.LastPresentedFrame;
            if isequal(frame.Trial, event{5}) && isequal(frame.Block, event{4}) && ...
                    any(strcmp(frame.Visible, 'Target'))
                trial.TargetOnsetS = frame.Time - StartTime;
                trial.FrameStart = frame.SampleIndex;
                trial.FrameStop = SR.SampleCount;
                trials(end + 1, 1) = trial;
            end
        end

        if activeTrial
            if isnan(trial.FrameStop)
                trial.FrameStop = SR.SampleCount;
            end

            trials(end) = trial;
        end

        TaskData.SessionStatus = 'error';
        TaskData.ErrorIdentifier = err.identifier;
        TaskData.ErrorMessage = err.message;
        if ~isempty(StartTime)
            failureTime = GetSecs;
            try
                if trialActive
                    logEvent('TrialError', failureTime);
                end

                if blockActive
                    logEvent('BlockEnd', failureTime);
                end

                Common.RecordEvent(RR, 'SessionError', failureTime, StartTime, []);
            catch triggerError
                warning('MEG:ErrorTrigger', '%s', triggerError.message);
            end

            StopTime = GetSecs;
            ER.AddStopTime('StopTime', StopTime - StartTime);
            RR.AddStopTime('StopTime', StopTime - StartTime);
        end

        TaskData = finish(TaskData);
        S.TaskData = TaskData; % caller saves partial data before reporting the error
        rethrow(err);
    end

    function time = flip(rawAxes, events, visible)
        % Presente l'image, ses marqueurs et l'échantillon de position.
        time = Common.PresentFrame(SR, RR, Cursor, rawAxes, StartTime, event, events, visible);
    end

    function time = drawFrame(deviation, showCursor, events)
        % Prépare l'image d'attente entre deux mouvements.
        if nargin < 3
            events = {};
        end

        BigCircle.Draw;
        Cross.Draw;
        rawAxes = ADAPT.UpdateCursor(Cursor, deviation);
        visible = {};
        if showCursor
            Cursor.Draw;
            visible = {'Cursor'};
        end

        time = flip(rawAxes, events, visible);
    end

    function time = drawBreakFrame(events)
        % Prépare une image de pause avec sa croix de fixation.
        if nargin < 1
            events = {};
        end

        % The break type comes from the block transition, not its duration:
        % accelerated long breaks remain blue even when they last 15 s.
        Cross.Draw;
        rawAxes = ADAPT.UpdateCursor(Cursor, 0);
        time = flip(rawAxes, events, {});
    end

    function logEvent(name, time)
        % Associe le marqueur à l'essai courant et demande son trigger.
        Common.RecordEvent(RR, name, time, StartTime, event);
    end

    function visible = drawFeedback()
        % Dessine le resultat et renvoie la liste des éléments visibles.
        visible = {'Target'};
        if trial.ValidTiming && trial.HitTarget
            Target.frameCurrentColor = [0 255 0];
        else
            Target.frameCurrentColor = [255 0 0];
        end

        Target.Draw;
        if trial.ValidTiming
            Point.Move(trial.EndpointXpx, trial.EndpointYpx);
            Point.Draw;
            visible{end + 1} = 'Endpoint';
            text = '';
        elseif strcmp(trial.Status, 'too_fast')
            text = 'Trop rapide';
        else
            text = 'Trop lent';
        end

        if ~isempty(text)
            DrawFormattedText(S.PTB.wPtr, text, 'center', 'center', S.Parameters.Text.Color);
            visible{end + 1} = 'SpeedFeedback';
        end
    end

    function output = finish(output)
        % Finalise les enregistreurs et assemble les tables de sortie.
        SR.ClearEmptySamples;
        OutRecorder.ClearEmptySamples;
        InRecorder.ClearEmptySamples;
        ER.ClearEmptyEvents;
        RR.ClearEmptyEvents;
        % Physical writes stay in emission order in TriggerLog; event times
        % include interpolated crossings and are sorted for software durations.
        [~, order] = sort(cell2mat(RR.Data(:, 2)));
        RR.Data = RR.Data(order, :);
        ER.ComputeDurations;
        RR.ComputeDurations;
        ER.MakeBlocks;
        try
            KL.GetQueue;
            KL.Stop;
            KL.ClearEmptyEvents;
            if ~isempty(KL.Data)
                KL.ScaleTime(StartTime);
                KL.ComputeDurations;
            else
                KL.KbEvents = [KL.Header(:) cell(numel(KL.Header), 1)];
            end
        catch loggerError
            warning('MEG:LoggerFinalize', '%s', loggerError.message);
        end

        output.ER = ER;
        output.RR = RR;
        output.KL = KL;
        output.SR = SR;
        output.OutRecorder = OutRecorder;
        output.InRecorder = InRecorder;
        output.Trials = struct2table(trials, 'AsArray', true);
        output.StartTime = StartTime;
        output.StopTime = StopTime;
        if isfield(S, 'TriggerLog')
            output.TriggerLog = struct2table(S.TriggerLog, 'AsArray', true);
        end
    end

    function stopLogger()
        % Tente d'arreter l'écoute du clavier à la sortie.
        try
            KL.Stop;
        catch
        end
    end

end

function SendParPortMessage(message, eventTime, startTime, event)
    % SENDPARPORTMESSAGE Envoie une impulsion, remet la sortie a zéro et journalise les horaires.
    % A logged successful write is not confirmation from the EEG acquisition.

    global S
    if ~isfield(S, 'ParPort')
        S.ParPort = 'Off';
    end

    if nargin < 2
        eventTime = GetSecs;
    end

    if nargin < 3
        startTime = 0;
    end

    if nargin < 4
        event = cell(1, 12);
    end

    if ~isfield(S, 'ParPortMessages') || ~isfield(S, 'TriggerCodebook')
        [S.ParPortMessages, S.TriggerCodebook] = Common.PrepareEventCodes();
        S.TriggerMapVersion = 1;
    end

    if ~any(strcmp(S.TriggerCodebook.Event, message))
        error('MEG:TriggerEvent', 'Unknown trigger event: %s', message);
    end

    if ~isfield(S, 'TriggerLog')
        S.TriggerLog = repmat(Common.TriggerLogTemplate(), 0, 1);
    end

    if ~isfield(S, 'TriggerLastZero')
        S.TriggerLastZero = NaN;
    end

    if ~isfield(S, 'TriggerLastGap')
        S.TriggerLastGap = S.ParPortMessages.gap;
    end

    mode = S.ParPort;
    switch mode
        case 'Off'
            outputs = {'Off'};
        case 'Parallel'
            outputs = {'Parallel'};
        case 'Arduino'
            outputs = {'Arduino'};
        case 'Both'
            outputs = {'Parallel', 'Arduino'};
        otherwise
            error('MEG:TriggerMode', 'Unknown trigger mode: %s', mode);
    end

    % Journalise chaque sortie avant toute écriture matérielle.
    detected = GetSecs;
    indices = zeros(size(outputs));
    for i = 1:numel(outputs)
        row = Common.TriggerLogTemplate();
        row.Event = message;
        row.Code = S.ParPortMessages.(message);
        row.Output = outputs{i};
        row.EventTimeS = eventTime - startTime;
        row.DetectedTimeS = detected - startTime;
        columns = [4 5 6 7 11 12];
        fields = {'Block', 'Trial', 'RotationDeg', 'TargetDeg', 'CursorVisible', 'Familiarisation'};
        for j = 1:numel(fields)
            if numel(event) >= columns(j) && ~isempty(event{columns(j)})
                row.(fields{j}) = event{columns(j)};
            end
        end

        S.TriggerLog(end + 1, 1) = row;
        indices(i) = numel(S.TriggerLog);
    end

    if strcmp(mode, 'Off')
        return;
    end

    duration = S.ParPortMessages.duration;
    gap = S.ParPortMessages.gap;
    if any(strcmp(message, {'TrialEnd', 'BlockEnd'}))
        duration = max(duration, S.ParPortMessages.endDuration);
        gap = max(gap, S.ParPortMessages.endGap);
    end

    try

        % Respecte le niveau bas, puis emet le code et son retour a zéro.
        if isfinite(S.TriggerLastZero)
            remaining = max(gap, S.TriggerLastGap) - (GetSecs - S.TriggerLastZero);
            if remaining > 0
                WaitSecs(remaining);
            end
        end

        for i = 1:numel(outputs)
            if ~isfield(S, 'TriggerPorts') || ~S.TriggerPorts.(outputs{i})
                error('MEG:TriggerNotOpen', 'Trigger output %s is not open.', outputs{i});
            end

            k = indices(i);
            S.TriggerLog(k).WriteCallTimeS = GetSecs - startTime;
            write(outputs{i}, S.ParPortMessages.(message));
            S.TriggerLog(k).WriteReturnTimeS = GetSecs - startTime;
        end

        WaitSecs(duration);
        for i = 1:numel(outputs)
            k = indices(i);
            S.TriggerLog(k).ResetCallTimeS = GetSecs - startTime;
            write(outputs{i}, 0);
            S.TriggerLog(k).ResetReturnTimeS = GetSecs - startTime;
        end

        S.TriggerLastZero = GetSecs;
        S.TriggerLastGap = gap;
        for k = indices
            S.TriggerLog(k).Sent = true;
            S.TriggerLog(k).Status = 'sent';
            S.TriggerLog(k).DelayFromEventMs = ...
                (S.TriggerLog(k).WriteCallTimeS - S.TriggerLog(k).EventTimeS) * 1000;
            S.TriggerLog(k).DelayFromDetectionMs = ...
                (S.TriggerLog(k).WriteCallTimeS - S.TriggerLog(k).DetectedTimeS) * 1000;
        end

        % Conserve l'echec et tente une remise a zéro avant de relayer l'erreur.
    catch err
        for i = 1:numel(outputs)
            k = indices(i);
            S.TriggerLog(k).Status = 'error';
            S.TriggerLog(k).ErrorIdentifier = err.identifier;
            S.TriggerLog(k).ErrorMessage = err.message;
            if ~isfield(S, 'TriggerPorts') || ~S.TriggerPorts.(outputs{i})
                continue;
            end

            try
                S.TriggerLog(k).ResetCallTimeS = GetSecs - startTime;
                write(outputs{i}, 0);
                S.TriggerLog(k).ResetReturnTimeS = GetSecs - startTime;
            catch
                % Leave the failed reset timestamp/exception in the audit trail.
            end
        end

        S.TriggerLastZero = GetSecs;
        S.TriggerLastGap = gap;
        rethrow(err);
    end
end

function write(output, code)
    % Écrit un octet sur la sortie sélectionnée.
    global S
    if strcmp(output, 'Parallel')
        WriteParPort(code);
    else
        IOPort('Write', S.h_ArduinoPort, uint8(code));
    end
end

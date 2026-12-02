function time = PresentFrame(SR, RR, Cursor, raw, startTime, event, events, visible)
    % PRESENTFRAME Affiche une image puis marque ses changements visuels réels.
    % visible contient les éléments dessinés ; events contient les marqueurs de phase.
    % All events on one frame have the same event time; pulses are serialized.

    global S
    if nargin < 7
        events = {};
    end

    if nargin < 8
        visible = {};
    end

    types = {'Center', 'Cursor', 'Target', 'Endpoint', 'SpeedFeedback'};
    if ~isfield(S, 'TriggerVisualState')
        S.TriggerVisualState = cell2struct(num2cell(false(size(types))), types, 2);
    end

    Screen('DrawingFinished', Cursor.wPtr);
    time = Screen('Flip', Cursor.wPtr);
    % Keep the last actually displayed frame even if a subsequent port write
    % fails, so a target that was shown remains recoverable in the partial MAT.
    S.LastPresentedFrame = struct('Time', time, 'Visible', {visible}, ...
        'Block', event{4}, 'Trial', event{5}, 'SampleIndex', SR.SampleCount + 1);
    try
        for i = 1:numel(events)
            Common.RecordEvent(RR, events{i}, time, startTime, event);
        end

        % Clear old states before reporting new appearances on the same frame.
        for value = [false true]
            for i = 1:numel(types)
                name = types{i};
                shown = any(strcmp(visible, name));
                if shown == value && shown ~= S.TriggerVisualState.(name)
                    if shown
                        suffix = 'On';
                    else
                        suffix = 'Off';
                    end

                    Common.RecordEvent(RR, [name suffix], time, startTime, event);
                    S.TriggerVisualState.(name) = shown;
                end
            end
        end
    catch err
        ADAPT.RecordSample(SR, time - startTime, Cursor, raw);
        rethrow(err);
    end

    ADAPT.RecordSample(SR, time - startTime, Cursor, raw);
end

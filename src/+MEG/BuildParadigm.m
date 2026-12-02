function paradigm = BuildParadigm(counterbalance, mode)
    % BUILDPARADIGM Construit les blocs UP_TO_Date, familiarisation comprise.
    % Columns: event, rotation (deg), trials, legacy scoring flag (always zero), cursor visible,
    %          absolute block number, familiarisation flag, pause before (s).
    % Rotation convention: positive = clockwise on screen.

    if ~ismember(counterbalance, 1:4)
        error('MEG:Order', 'Counterbalance must be 1..4.');
    end

    if ~ischar(mode)
        error('MEG:Mode', 'Mode must be a char vector.');
    end

    switch mode
        case {'Acquisition', 'RealisticDebug'}
            trials = 48;
            familiarisationTrials = 16;
            longBreak = 150;
        case 'FastDebug'
            trials = 20;
            familiarisationTrials = 16;
            longBreak = 15;
        otherwise
            error('MEG:Mode', 'Unsupported mode: %s', mode);
    end

    shortBreak = 15;

    % Cross counterbalancing from the four diagrams on page 2 of the protocol.
    %   1: +30 visible first, -30 invisible second
    %   2: -30 visible first, +30 invisible second
    %   3: +30 invisible first, -30 visible second
    %   4: -30 invisible first, +30 visible second
    rotationFirst  = [30 -30 30 -30];
    visibilityFirst = [1 1 0 0];
    rotationSecond = -rotationFirst;
    visibilitySecond = 1 - visibilityFirst;
    i = counterbalance;

    paradigm = {
            'Direct_Pre'       0   familiarisationTrials 0 1 0 1 0;
            'Direct_Pre'       0   trials                 0 1 1 0 0;
            'No_vision'        0   trials                 0 0 2 0 shortBreak;
            eventName(rotationFirst(i), ...
                visibilityFirst(i)) rotationFirst(i)  trials 0 visibilityFirst(i) 3 0 longBreak;
            eventName(rotationFirst(i), ...
                visibilityFirst(i)) rotationFirst(i)  trials 0 visibilityFirst(i) 4 0 shortBreak;
            'Direct_Pre'                                0  trials 0 1 5 0 shortBreak;
            eventName(rotationSecond(i), ...
                visibilitySecond(i)) rotationSecond(i) trials 0 visibilitySecond(i) 6 0 longBreak;
            eventName(rotationSecond(i), ...
                visibilitySecond(i)) rotationSecond(i) trials 0 visibilitySecond(i) 7 0 shortBreak;
            'Direct_Pre'                                0  trials 0 1 8 0 shortBreak
        };
end

function name = eventName(rotation, visible)
    % Nomme la condition à partir de la rotation et du feedback visuel.
    if rotation == 0 && visible
        name = 'Direct_Pre';
    elseif ~visible
        name = 'No_vision';
    else
        name = 'Deviation';
    end
end

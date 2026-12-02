function [ER, RR, KL, SR, OutRecorder, InRecorder] = PrepareRecorders(EP)
    % PREPARERECORDERS Prépare les enregistreurs d'événements, clavier et trajectoire.

    global S

    %% Prepare Event Recorder

    % Create
    switch S.Task
        case 'SEQ'
            ER = EventRecorder({ 'event_name', 'onset(s)', 'durations(s)', 'sequence_results' }, size(EP.Data, 1));
        case {'ADAPT', 'ADAPT_Reward', 'ADAPT_Punishment'}
            ER = EventRecorder(EP.Header, size(EP.Data, 1));
    end

    % Prepare
    ER.AddStartTime('StartTime', 0);

    %% Response recorder

    % Create
    switch S.Task
        case 'SEQ'

            RR = EventRecorder({ 'event_name', 'onset(s)', 'duration(s)', 'content' }, ...
                5000); % high arbitrary value : preallocation of memory

        case {'ADAPT', 'ADAPT_Reward', 'ADAPT_Punishment'}

            RR = EventRecorder(EP.Header, max(5000, 32 * size(EP.Data, 1)));

            metadata = {'Block', 'Trial', 'RequestedIntervalS', 'RotationDeg', 'ScoringEnabled', 'TargetDeg'};
            OutRecorder = SampleRecorder([metadata {'FrameStart', 'FrameStop', ...
                'ReactionTimeMs', 'MovementTimeMs', 'AbsoluteErrorDeg', 'Points', 'InvalidTiming'}], 5000);
            InRecorder = SampleRecorder([metadata {'FrameStart', 'FrameStop', ...
                'ReturnReactionTimeMs', 'ReturnTravelTimeMs', 'ReturnStabilizationTimeMs', ...
                'ReturnTotalTimeMs', 'ReturnRequired', 'ReturnComplete'}], 5000);

    end

    % Prepare
    RR.AddStartTime('StartTime', 0);

    %% Sample recorder

    SR = SampleRecorder({'TimeS', 'CursorXpx', 'CursorYpx', 'CursorRpx', 'CursorThetaDeg', ...
        'InputXpx', 'InputYpx', 'DeviceX', 'DeviceY', 'ZeroX', 'ZeroY'}, ...
        round(EP.Data{end, 2} * S.PTB.FPS * 1.20)); % ( duration of the task +20% )

    %% Prepare the logger of MRI triggers

    KbName('UnifyKeyNames');

    keys = cell2mat(struct2cell(S.Parameters.Keybinds)');
    KL = KbLogger([keys S.Parameters.Fingers.All], ...
        [KbName(keys) S.Parameters.Fingers.Names]);

    % Start recording events
    KL.Start;

end % function

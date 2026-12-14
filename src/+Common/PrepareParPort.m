function codes = PrepareParPort()
    % PREPAREPARPORT Vérifie et ouvre les sorties de triggers avant l'affichage.

    global S
    [codes, S.TriggerCodebook] = Common.PrepareEventCodes();
    S.ParPortMessages = codes;
    S.TriggerMapVersion = 1;
    S.TriggerLog = repmat(Common.TriggerLogTemplate(), 0, 1);
    S.TriggerLastZero = NaN;
    S.TriggerLastGap = codes.gap;
    S.TriggerPorts = struct('Parallel', false, 'Arduino', false);
    if ~ismember(S.ParPort, {'Off', 'Parallel', 'Arduino', 'Both'})
        error('MEG:TriggerMode', 'Unknown trigger mode: %s', S.ParPort);
    end

    try
        if ismember(S.ParPort, {'Parallel', 'Both'})
            for name = {'OpenParPort', 'WriteParPort'}
                if exist(name{1}, 'file') == 0
                    error('MEG:MissingParallelPort', ...
                        '%s est absent du chemin MATLAB. Installez les fonctions du poste EEG.', name{1});
                end
            end

            S.TriggerPorts.Parallel = true;
            OpenParPort();
            WriteParPort(0);
        end

        if ismember(S.ParPort, {'Arduino', 'Both'})
            S.h_ArduinoPort = Common.OpenCOMArduinoPort();
            if isempty(S.h_ArduinoPort)
                error('MEG:TriggerConnection', 'Le port Arduino est indisponible.');
            end

            S.TriggerPorts.Arduino = true;
        end

        if ~strcmp(S.ParPort, 'Off')
            S.TriggerLastZero = GetSecs;
        end
    catch err
        Common.CloseTriggerPorts();
        rethrow(err);
    end
end

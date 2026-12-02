function CloseTriggerPorts()
    % CLOSETRIGGERPORTS Remet les sorties a zéro et tente de fermer chaque port ouvert.

    global S
    if ~isstruct(S) || ~isfield(S, 'TriggerPorts')
        return;
    end

    if S.TriggerPorts.Parallel
        try
            WriteParPort(0);
        catch err
            warning('MEG:TriggerReset', 'Parallel reset: %s', err.message);
        end

        if exist('CloseParPort', 'file') ~= 0
            try
                CloseParPort();
            catch err
                warning('MEG:TriggerClose', '%s', err.message);
            end
        end

        S.TriggerPorts.Parallel = false;
    end

    if S.TriggerPorts.Arduino
        try
            IOPort('Write', S.h_ArduinoPort, uint8(0));
        catch err
            warning('MEG:TriggerReset', 'Arduino reset: %s', err.message);
        end

        try
            Common.CloseCOMArduinoPort();
        catch err
            warning('MEG:TriggerClose', '%s', err.message);
        end

        S.TriggerPorts.Arduino = false;
    end
end

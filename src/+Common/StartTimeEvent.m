function StartTime = StartTimeEvent
    % STARTTIMEEVENT Attend la synchronisation et renvoie l'origine temporelle du run.

    global S

    switch S.OperationMode
        case 'Acquisition'
            HideCursor(S.ScreenID)
        case 'FastDebug'
            % HideCursor(S.ScreenID)
        case 'RealisticDebug'
            HideCursor(S.ScreenID)
        otherwise
    end

    % Synchronization
    StartTime = WaitForTTL;

end % function

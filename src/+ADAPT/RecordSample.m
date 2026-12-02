function RecordSample(SR, time, Cursor, rawAxes)
    % RECORDSAMPLE Enregistre position du curseur, entrée brute et zéro courant.

    global S newX newY
    row = [time Cursor.X Cursor.Y Cursor.R Cursor.Theta];
    % Five-column recorders are still accepted by standalone calibration tools.
    if SR.Columns > 5
        if isempty(rawAxes)
            rawAxes = [NaN NaN];
        end

        row = [row newX newY rawAxes S.Joystick.Center];
    end

    SR.AddSample(row);
end

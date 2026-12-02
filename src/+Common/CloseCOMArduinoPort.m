function CloseCOMArduinoPort(h_arduinoport)
    % CLOSECOMARDUINOPORT Ferme le port Arduino fourni ou celui de la session.

    global S
    if nargin < 1
        h_arduinoport = S.h_ArduinoPort;
    end

    IOPort('Close', h_arduinoport);

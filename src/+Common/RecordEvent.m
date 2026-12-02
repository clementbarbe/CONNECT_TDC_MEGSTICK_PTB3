function RecordEvent(RR, name, time, startTime, event, duration)
    % RECORDEVENT Enregistre l'événement logiciel puis demande son trigger.

    if nargin < 6
        duration = [];
    end

    if isempty(event)
        event = {'Session', 0, 0, [], [], [], [], [], [], [], [], []};
    end

    % Record the detection before touching hardware; an I/O failure still leaves
    % this event and the failed write in the partial acquisition.
    RR.AddEvent([{[name '__' event{1}], time - startTime, duration} event(4:end)]);
    Common.SendParPortMessage(name, time, startTime, event);
end

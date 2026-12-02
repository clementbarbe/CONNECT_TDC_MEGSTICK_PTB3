function LinkToWindowPtr(obj, wPtr)
    % LINKTOWINDOWPTR Associe l'objet à une fenêtre PTB valide.

    try
        Screen('GetWindowInfo', wPtr); % assert window exists and it's pointer is correct
        obj.wPtr = wPtr;
    catch err
        rethrow(err)
    end

end % function

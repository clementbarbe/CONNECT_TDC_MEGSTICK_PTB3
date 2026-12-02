function Draw(obj)
    % DRAW Dessine la croix dans le tampon PTB.

    obj.AssertReady

    Screen('DrawLines', obj.wPtr, obj.allCoords, ...
        obj.width, obj.currentColor, obj.center);

end % function

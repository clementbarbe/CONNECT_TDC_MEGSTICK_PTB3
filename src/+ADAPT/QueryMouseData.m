function [newX, newY] = QueryMouseData(wPtr, Xorigin, Yorigin, ScreenHeight)

    % QUERYMOUSEDATA Convertit la souris PTB en coordonnees centrees, Y positif vers le haut.
    [x, y] = GetMouse(wPtr); % (x,y) in PTB coordiantes

    % PTB coordinates to Origin coordinates
    newX =  x - Xorigin;
    newY = -y - Yorigin + ScreenHeight;

end % function

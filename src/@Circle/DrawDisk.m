function DrawDisk(obj)

    % DRAWDISK Dessine le disque de fond.
    Screen('FillOval', obj.wPtr, ...
        obj.diskCurrentColor, ...
        obj.Rect);

end % function

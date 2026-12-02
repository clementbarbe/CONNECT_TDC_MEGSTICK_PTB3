function Draw(obj)
    % DRAW Dessine le cercle, son fond et sa valeur selon les options actives.

    obj.AssertReady

    if obj.filled
        obj.DrawDisk
    end

    if obj.valued
        obj.DrawValue
    end

    obj.DrawFrame

end % function

function Draw(obj, finger)
    % DRAW Dessine les indicateurs des doigts et la réponse courante.

    if ~exist('finger', 'var')
        finger = [];
    end

    obj.DrawBase
    obj.DrawOval(finger)

end % function

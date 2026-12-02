function  too = istooOut(preDot, currentDot, R)
    % ISTOOOUT Teste la proximite du cercle à partir du dernier deplacement.

    distance = sqrt((currentDot.X - preDot.X)^2 + (currentDot.Y - preDot.Y)^2);

    if R - currentDot.R <= distance + 10
        too = 1;
    else
        too = 0;
    end

end

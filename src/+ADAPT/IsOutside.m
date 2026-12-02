function outside = IsOutside(Cursor, Target)
    % ISOUTSIDE Teste le chevauchement curseur/cible selon le critere historique.

    distance = sqrt((Cursor.Xptb - Target.Xptb)^2 + (Cursor.Yptb - Target.Yptb)^2);

    if distance < (Target.diameter + Cursor.diameter) / 2
        outside = 1;
    else
        outside = 0;
    end

end % function

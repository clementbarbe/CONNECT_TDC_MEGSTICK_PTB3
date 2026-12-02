function Catch(err)
    % CATCH Ferme l'affichage, restaure le curseur et relaie l'exception.

    sca;
    Priority(0);
    ShowCursor;
    rethrow(err);

end % function

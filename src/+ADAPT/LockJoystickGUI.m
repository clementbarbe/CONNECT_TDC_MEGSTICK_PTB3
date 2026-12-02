function cleanup = LockJoystickGUI(fig)
    % LOCKJOYSTICKGUI Verrouille le menu et renvoie un objet qui le restaure à la sortie.

    controls = findall(fig, 'Type', 'uicontrol');
    previous = get(controls, 'Enable');
    if ischar(previous)
        previous = {previous};
    end

    set(controls, 'Enable', 'off');
    cleanup = onCleanup(@() restore(controls, previous));
end

function restore(controls, previous)
    % Rétablit l'etat des contrôles encore presents.
    for index = 1:numel(controls)
        if ishghandle(controls(index))
            set(controls(index), 'Enable', previous{index});
        end
    end
end

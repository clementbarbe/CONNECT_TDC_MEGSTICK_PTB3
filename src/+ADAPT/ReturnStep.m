function state = ReturnStep(state, raw, time, limits, settings, referenceCenter, initialRaw)
    % RETURNSTEP Met à jour les temps de retour dans le repère calibré, avant rotation.
    % Réaction : premier déplacement vers le centre dépassant le seuil courant.
    % Arrivée : début du dernier maintien continu dans la zone de départ.

    if isempty(state)
        initial = ADAPT.NormalizeJoystickAxes(initialRaw, referenceCenter, limits);
        hardware = ADAPT.NormalizeJoystickAxes(initialRaw, [0 0], limits);
        required = norm(initial) > settings.ReturnRadius || norm(hardware) > settings.MaxCenterRadius;
        distanceToZone = max(norm(initial) - settings.ReturnRadius, ...
            norm(hardware) - settings.MaxCenterRadius);
        threshold = min(settings.MovementThreshold, max(eps, distanceToZone / 2));
        state = struct('Onset', time, 'Initial', initial, 'MovementOnset', NaN, ...
            'Arrival', NaN, 'StableAt', NaN, 'Center', [NaN NaN], ...
            'Spread', [NaN NaN], 'Required', required, 'Threshold', threshold, 'Samples', zeros(0, 2), ...
            'Times', zeros(0, 1), 'InZone', false, 'Complete', false);
    end

    if state.Complete
        return;
    end

    % Détecte le premier deplacement vers le centre.
    position = ADAPT.NormalizeJoystickAxes(raw, referenceCenter, limits);
    if state.Required && isnan(state.MovementOnset) && ...
            norm(state.Initial) - norm(position) >= state.Threshold
        state.MovementOnset = time;
    end

    % Ne conserve que la fenêtre recente nécessaire au maintien.
    state.Samples(end + 1, :) = raw;
    state.Times(end + 1, 1) = time;
    first = find(state.Times >= time - settings.StableDuration, 1);
    first = max(1, first - 1);
    state.Samples = state.Samples(first:end, :);
    state.Times = state.Times(first:end);
    [center, stable, spread, inZone] = ADAPT.JoystickRestCenter( ...
        state.Samples, state.Times, limits, settings, referenceCenter);

    % Une sortie de zone invalide l'arrivee et le maintien en cours.
    if inZone && ~state.InZone
        state.Arrival = time;
    end

    if ~inZone
        state.Arrival = NaN;
        state.Samples = zeros(0, 2);
        state.Times = zeros(0, 1);
    end

    state.InZone = inZone;
    if stable
        state.Complete = true;
        state.StableAt = time;
        state.Center = center;
        state.Spread = spread;
    end
end

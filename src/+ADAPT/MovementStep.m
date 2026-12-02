function state = MovementStep(state, previousXY, xy, time, geometry, parameters)
    % MOVEMENTSTEP Met à jour le mouvement et détermine une seule issue par essai.
    % Positions et rayons en pixels ; temps absolus GetSecs en secondes.
    % State starts with Onset and LastTime at target appearance.

    if state.Finished
        return;
    end

    % Départ : interpolation de la sortie de la zone centrale.
    if isnan(state.DepartureTime) && norm(xy) > geometry.CenterExitRadius
        f = ADAPT.SegmentCircleCrossing(previousXY, xy, geometry.CenterExitRadius);
        if isnan(f)
            f = 0;
        end

        state.DepartureTime = state.LastTime + f * (time - state.LastTime);
        state.DepartureXY = previousXY + f * (xy - previousXY);
    end

    % Absence de départ dans la fenêtre de réponse.
    responseDeadline = state.Onset + parameters.TrialMaxDuration;
    if (isnan(state.DepartureTime) && time >= responseDeadline) || ...
            (isfinite(state.DepartureTime) && state.DepartureTime > responseDeadline)
        state.Finished = true;
        state.Status = 'no_response';
        state.DepartureTime = NaN;
        state.DepartureXY = [NaN NaN];
        state.EndTime = responseDeadline;
        state.LastTime = time;
        return
    end

    % Premier franchissement : cible ou grand cercle.
    fraction = Inf;
    method = 'none';
    if norm(previousXY) < geometry.RingRadius && norm(xy) >= geometry.RingRadius
        fraction = ADAPT.SegmentCircleCrossing(previousXY, xy, geometry.RingRadius);
        method = 'ring_crossing';
    end

    f = ADAPT.SegmentCircleCrossing(previousXY - geometry.TargetXY, ...
        xy - geometry.TargetXY, geometry.HitRadius);
    if isfinite(f) && f < fraction
        fraction = f;
        method = 'target_entry';
    end

    % Classement unique : touche, manque, trop rapide ou trop lent.
    endpointTime = state.LastTime + fraction * (time - state.LastTime);
    if isnan(state.DepartureTime)
        % Still waiting inside the response window.
    elseif isfinite(fraction) && endpointTime - state.DepartureTime <= parameters.TravelMaxDuration + 1e-9
        state.Finished = true;
        state.EndTime = endpointTime;
        state.EndpointXY = previousXY + fraction * (xy - previousXY);
        state.EndpointMethod = method;
        state.Hit = norm(state.EndpointXY - geometry.TargetXY) <= geometry.HitRadius + 1e-9;
        state.ValidTiming = endpointTime - state.DepartureTime >= parameters.TravelMinDuration - 1e-9;
        if ~state.ValidTiming
            state.Status = 'too_fast';
        elseif state.Hit
            state.Status = 'hit';
        else
            state.Status = 'miss';
        end
    elseif time - state.DepartureTime >= parameters.TravelMaxDuration
        state.Finished = true;
        state.Status = 'too_slow';
        state.EndTime = state.DepartureTime + parameters.TravelMaxDuration;
        f = max(0, min(1, (state.EndTime - state.LastTime) / (time - state.LastTime)));
        state.EndpointXY = previousXY + f * (xy - previousXY);
        state.EndpointMethod = 'timeout';
    end

    state.LastTime = time;
end

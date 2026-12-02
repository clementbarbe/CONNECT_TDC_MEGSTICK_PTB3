function points = ScoreTrial(hit, validTiming, absoluteError, enabled, parameters)
    % SCORETRIAL Calcule les points selon les anciennes règles de score.

    points = 0;
    if ~enabled || ~validTiming
        return;
    end

    if hit
        points = parameters.HitTarget;
    elseif isfinite(absoluteError)
        points = ADAPT.getNote(absoluteError, parameters.AnglesError, parameters.Points);
    end
end

function points = ScoreTrial(hit,validTiming,absoluteError,enabled,parameters)
%SCORETRIAL Apply the same scoring gate to hits, misses and invalid trials.
points = 0;
if ~enabled || ~validTiming, return; end
if hit
    points = parameters.HitTarget;
elseif isfinite(absoluteError)
    points = ADAPT.getNote(absoluteError,parameters.AnglesError,parameters.Points);
end
end

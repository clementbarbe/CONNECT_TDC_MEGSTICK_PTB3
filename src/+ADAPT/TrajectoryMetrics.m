function metrics = TrajectoryMetrics(samples, targetDeg)
    % TRAJECTORYMETRICS Calcule l'aire de trajectoire en pixels carrés et la vitesse en pixels/s.

    metrics = struct('AUC', NaN, 'SignedAUC', NaN, 'PeakVelocity', NaN, 'PeakSample', NaN);
    if size(samples, 1) < 2
        return;
    end

    xy = samples(:, 2:3);
    a = targetDeg * pi / 180;
    xy = xy * [cos(a) -sin(a); sin(a) cos(a)];
    metrics.SignedAUC = trapz(xy(:, 1), xy(:, 2));
    metrics.AUC = abs(metrics.SignedAUC);
    dt = diff(samples(:, 1));
    speed = hypot(diff(xy(:, 1)), diff(xy(:, 2))) ./ dt;
    speed(dt <= 0 | ~isfinite(speed)) = NaN;
    if any(isfinite(speed))
        [metrics.PeakVelocity, metrics.PeakSample] = max(speed, [], 'omitnan');
    end
end

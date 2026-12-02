function fraction = SegmentCircleCrossing(p0, p1, radius)
    % SEGMENTCIRCLECROSSING Renvoie la premiere intersection sur le segment, ou NaN.

    d = p1 - p0;
    a = dot(d, d);
    fraction = NaN;
    if a == 0
        return;
    end

    b = 2 * dot(p0, d);
    c = dot(p0, p0) - radius^2;
    discriminant = b * b - 4 * a * c;
    if discriminant < 0
        return;
    end

    rootsT = [(-b - sqrt(discriminant)) / (2 * a), (-b + sqrt(discriminant)) / (2 * a)];
    inside = rootsT(rootsT >= -1e-12 & rootsT <= 1 + 1e-12);
    if ~isempty(inside)
        fraction = max(0, min(1, min(inside)));
    end
end

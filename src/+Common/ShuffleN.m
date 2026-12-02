function [out] = ShuffleN(in, N)
    % SHUFFLEN Concatene N melanges indépendants du vecteur fourni.

    out = [];

    for i = 1:N

        out = [out Shuffle(in)];

    end % for

end % function

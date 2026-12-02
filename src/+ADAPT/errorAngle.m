function [eAngle, signedError] = errorAngle(aTarget, aCursor)
    % ERRORANGLE Calcule les erreurs angulaires absolue et signee, en degres.

    signedError = mod(aCursor - aTarget + 180, 360) - 180;
    eAngle = abs(signedError);
end

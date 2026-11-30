function [eAngle, signedError] = errorAngle(aTarget,aCursor)
%ERRORANGLE Shortest error in degrees; positive is counterclockwise.
signedError = mod(aCursor-aTarget+180,360)-180;
eAngle = abs(signedError);
end


function paradigm = BuildParadigm(counterbalance, mode)
%BUILDPARADIGM Complete UP_TO_Date session, including familiarisation.
% Columns: event, rotation (deg), trials, reward flag, cursor visible,
%          absolute block number, familiarisation flag, pause before (s).
% Rotation convention: positive = clockwise on screen.
if ~ismember(counterbalance,1:4), error('MEG:Order','Counterbalance must be 1..4.'); end
if ~ischar(mode), error('MEG:Mode','Mode must be a char vector.'); end

switch mode
    case {'Acquisition','RealisticDebug'}
        trials = 48;
        familiarisationTrials = 4;
        longBreak = 150;
    case 'FastDebug'
        trials = 20;
        familiarisationTrials = 4;
        longBreak = 15;
    otherwise
        error('MEG:Mode','Unsupported mode: %s',mode);
end

% Cross counterbalancing from the four diagrams on page 2 of the protocol.
%   1: +30 visible first, -30 invisible second
%   2: -30 visible first, +30 invisible second
%   3: +30 invisible first, -30 visible second
%   4: -30 invisible first, +30 visible second
rotationFirst  = [30 -30 30 -30];
visibilityFirst = [1 1 0 0];
rotationSecond = -rotationFirst;
visibilitySecond = 1 - visibilityFirst;
i = counterbalance;

paradigm = {
        'Direct_Pre'       0   familiarisationTrials 0 1 0 1 0;
        'Direct_Pre'       0   trials                 0 1 1 0 0;
        'No_vision'        0   trials                 0 0 2 0 10;
        eventName(rotationFirst(i),visibilityFirst(i)) rotationFirst(i)  trials 1 visibilityFirst(i) 3 0 longBreak;
        eventName(rotationFirst(i),visibilityFirst(i)) rotationFirst(i)  trials 1 visibilityFirst(i) 4 0 10;
        'Direct_Pre'                                0  trials 0 1 5 0 10;
        eventName(rotationSecond(i),visibilitySecond(i)) rotationSecond(i) trials 1 visibilitySecond(i) 6 0 longBreak;
        eventName(rotationSecond(i),visibilitySecond(i)) rotationSecond(i) trials 1 visibilitySecond(i) 7 0 10;
        'Direct_Pre'                                0  trials 0 1 8 0 10
    };
end

function name = eventName(rotation, visible)
if rotation == 0 && visible
    name = 'Direct_Pre';
elseif ~visible
    name = 'No_vision';
else
    name = 'Deviation';
end
end

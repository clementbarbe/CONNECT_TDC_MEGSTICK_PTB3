classdef baseObject < handle
    % BASEOBJECT Partage la fenêtre PTB et les operations communes aux objets graphiques.

    properties

        wPtr = '' % Pointer to the PTB screen window

    end

    methods

        % --- Constructor -------------------------------------------------
        % no constructor : this is a 'virtual' object

    end

end % classdef

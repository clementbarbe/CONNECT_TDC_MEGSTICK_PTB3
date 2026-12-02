classdef Text < baseObject
    % TEXT Représente un texte et sa position dans la fenêtre PTB.

    %% Properties

    properties

        % Parameters

        color

        content

        Xptb
        Yptb

        % Internal variables

    end % properties

    %% Methods

    methods

        function self = Text(color, content, Xptb, Yptb)
            % Initialise les propriétés ; sans argument, crée un objet vide.

            if nargin > 0

                self.color   = color;
                self.content = content;
                self.Xptb    = Xptb;
                self.Yptb    = Yptb;

            else
                % Create empty instance
            end

        end

    end % methods

end % class

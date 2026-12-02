classdef FixationCross < baseObject
    % FIXATIONCROSS Représente une croix de fixation PTB.

    %% Properties

    properties

        % Parameters

        dim          = zeros(0)   % size of cross arms, in pixels
        width        = zeros(0)   % width of each arms, in pixels
        baseColor    = zeros(0, 4) % [R G B a] from 0 to 255
        currentColor = zeros(0, 4) % [R G B a] from 0 to 255
        center       = zeros(0, 2) % [ CenterX CenterY ] of the cross, in pixels

        % Internal variables

        allCoords = zeros(2, 4) % coordinates of the cross for PTB, in pixels

    end % properties

    %% Methods

    methods

        function obj = FixationCross(dim, width,  color, center)
            % Initialise les propriétés ; sans argument, crée un objet vide.

            if nargin > 0

                % --- dim ----
                assert(isscalar(dim) && isnumeric(dim) && dim > 0 && dim == round(dim), ...
                    'dim = size of cross arms, in pixels')

                % --- width ----
                assert(isscalar(width) && isnumeric(width) && width > 0 && width == round(width), ...
                    'width = width of each arms, in pixels')

                % --- color ----
                assert(isvector(color) && isnumeric(color) && all(uint8(color) == color), ...
                    'color = [R G B a] from 0 to 255')

                % --- center ----
                assert(isvector(center) && isnumeric(center) && all(center > 0) && ...
                    all(center == round(center)), ...
                    'center = [ CenterX CenterY ] of the cross, in pixels')

                obj.dim          = dim;
                obj.width        = width;
                obj.baseColor    = color;
                obj.currentColor = color;
                obj.center       = center;

                obj.GenerateCoords

            else
                % Create empty instance
            end

        end

    end % methods

end % class

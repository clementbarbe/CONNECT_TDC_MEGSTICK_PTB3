function Plot(self)
    % PLOT Affiche l'image dans une figure MATLAB.

    figure('Name', self.filename, 'NumberTitle', 'off');

    image(self.X)
    axis equal

end % function

function prevScale = Rescale(self, newScale)
    % RESCALE Change l'échelle de l'image et renvoie la précédente.

    assert(isnumeric(newScale) && isscalar(newScale) && newScale > 0, 'newScale must be a positive scalar value')

    prevScale = self.scale;

    self.scale = newScale;

    self.GenerateRect;

end % function

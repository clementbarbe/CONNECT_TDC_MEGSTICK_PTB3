function [texturePtr] = MakeTexture(self)
    % MAKETEXTURE Cree la texture PTB à partir de l'image et de son canal alpha.

    assert(~isempty(self.wPtr), 'use LinkToWindowPtr first')

    texturePtr = Screen('MakeTexture', self.wPtr, cat(3, self.X, self.alpha));

    self.texturePtr = texturePtr;

end % function

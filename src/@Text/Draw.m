function Draw(self, content)
    % DRAW Dessine le texte courant, ou le contenu fourni.

    if nargin > 1
        self.content = content;
    end

    DrawFormattedText(self.wPtr, self.content, self.Xptb, self.Yptb, self.color);

end % function

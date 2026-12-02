function note = getNote(angle, anglesReference, notesReference)
    % GETNOTE Associe une note à l'intervalle angulaire contenant la valeur.

    index = discretize(angle, anglesReference);
    note  = notesReference(index);

end

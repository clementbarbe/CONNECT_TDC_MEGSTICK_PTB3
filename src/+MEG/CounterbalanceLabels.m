function labels = CounterbalanceLabels()
    % COUNTERBALANCELABELS Construit les libelles du menu à partir du planning reel.

    labels = cell(1, 4);
    for order = 1:4
        p = MEG.BuildParadigm(order, 'Acquisition');
        visibility = {'sans curseur', 'visible'};
        labels{order} = sprintf('%c : %+d %s / %+d %s', ...
            'A' + order - 1, p{4, 2}, visibility{p{4, 5} + 1}, ...
            p{7, 2}, visibility{p{7, 5} + 1});
    end
end

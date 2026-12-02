function PLOT_ALL(S)
    % PLOT_ALL Lance les graphiques historiques des trajectoires et statistiques.

    fprintf('Plotting... \n')

    ADAPT.Stats.plot_trajectories     (S)
    % ADAPT.Stats.plot_evolution_inBlock( S )

    % ADAPT.Stats.plot_stat_by_reward   ( S )
    % ADAPT.Stats.plot_stat_by_target   ( S )

    fprintf('... done \n')

end % function

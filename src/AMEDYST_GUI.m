function handles = AMEDYST_GUI()
    % AMEDYST_GUI Construit le menu de lancement de la session MEG.

    fig = findall(0, 'Type', 'figure', 'Tag', mfilename);
    if ~isempty(fig)
        handles = guidata(fig(1));
        if isfield(handles, 'MenuVersion') && handles.MenuVersion == 5
            [labels, ~] = joystickConversionChoices();
            if isfield(handles, 'JoystickProfile')
                labels{end + 1} = handles.JoystickProfile.Label;
            end

            set(handles.popup_JoystickConversion, 'String', labels);
            set(handles.popup_Counterbalance, 'String', MEG.CounterbalanceLabels());
            figure(fig(1));
            return
        end

        close(fig);
    end

    color = [0.9 0.9 0.9];
    fig = figure('HandleVisibility', 'off', 'MenuBar', 'none', 'Toolbar', 'none', ...
        'Name', 'AMEDYST - Session MEG', 'NumberTitle', 'off', 'Units', 'pixels', ...
        'Position', [20 20 850 850], 'Tag', mfilename, 'Color', color);
    handles.AMEDYST_GUI = fig;
    handles.MenuVersion = 5;

    % Participant et dernier fichier sauvegarde.
    subject = uipanel(fig, 'Title', 'Participant et donnees', 'Units', 'normalized', ...
        'Position', [0.04 0.83 0.92 0.14], 'BackgroundColor', color, 'ForegroundColor', [0.1 0.1 0.1]);
    label(subject, [0.03 0.65 0.22 0.20], 'Identifiant participant');
    handles.edit_SubjectID = control(subject, 'edit', [0.03 0.18 0.22 0.40], '');
    handles.pushbutton_Check_SubjectID_data = control(subject, 'pushbutton', ...
        [0.28 0.18 0.24 0.40], 'Voir les donnees');
    set(handles.pushbutton_Check_SubjectID_data, 'Callback', ...
        @(~, ~)checkSubjectData(handles.edit_SubjectID));
    handles.text_LastFileNameAnnouncer = label(subject, [0.55 0.65 0.42 0.20], 'Derniere session');
    handles.text_LastFileName = label(subject, [0.55 0.06 0.42 0.56], '');
    set(handles.text_LastFileName, 'FontSize', 8);

    % Affichage et sorties de triggers.
    displayPanel = uipanel(fig, 'Title', 'Affichage et marqueurs', 'Units', 'normalized', ...
        'Position', [0.04 0.69 0.92 0.12], 'BackgroundColor', color, 'ForegroundColor', [0.1 0.1 0.1]);
    handles.checkbox_WindowedScreen = control(displayPanel, 'checkbox', ...
        [0.03 0.18 0.28 0.46], 'Mode fenetre (test)');
    label(displayPanel, [0.34 0.60 0.20 0.24], 'Ecran');
    handles.listbox_Screens = control(displayPanel, 'popupmenu', [0.34 0.17 0.20 0.35], {'0'});
    populateScreens(handles.listbox_Screens, []);
    label(displayPanel, [0.59 0.60 0.38 0.24], 'Sortie des triggers EEG / MEG');
    handles.popup_TriggerOutput = control(displayPanel, 'popupmenu', ...
        [0.59 0.17 0.38 0.35], {'Desactives', 'Port parallele', 'COM / Arduino', 'Parallele + Arduino'});
    set(handles.popup_TriggerOutput, 'Value', 2);

    % Connexion du joystick et conditions de la session.
    handles.uipanel_Task_ADAPT = uipanel(fig, 'Title', 'Session complete : familiarisation et blocs 1 a 8', ...
        'Units', 'normalized', 'Position', [0.04 0.18 0.92 0.49], 'BackgroundColor', color, ...
            'ForegroundColor', [0.1 0.1 0.1]);
    panel = handles.uipanel_Task_ADAPT;
    handles.uipanel_CursorInput = uibuttongroup(panel, 'Title', 'Entree du curseur', ...
        'Units', 'normalized', 'Position', [0.04 0.44 0.59 0.52], 'BackgroundColor', color, ...
            'ForegroundColor', [0.1 0.1 0.1]);
    inputPanel = handles.uipanel_CursorInput;
    handles.radiobutton_Joystick = control(inputPanel, 'radiobutton', [0 0 0.2 0.2], 'Joystick');
    set(handles.radiobutton_Joystick, 'Tag', 'radiobutton_Joystick');
    handles.radiobutton_Mouse = control(inputPanel, 'radiobutton', [0.2 0 0.2 0.2], 'Souris (test)');
    set(handles.radiobutton_Mouse, 'Tag', 'radiobutton_Mouse');
    handles.pushbutton_JoystickCalibration = control(inputPanel, 'pushbutton', [0.4 0 0.2 0.2], 'Calibration');
    set(handles.pushbutton_JoystickCalibration, 'Callback', @joystick_calibration);
    defaults = ADAPT.JoystickSettings();
    handles.edit_xmin_ymin_xmax_ymax = control(inputPanel, 'edit', [0 0.3 0.9 0.2], ...
        num2str(defaults.DefaultCalibration));
    set(inputPanel, 'SelectedObject', handles.radiobutton_Joystick);
    label(panel, [0.65 0.80 0.32 0.10], 'Contrebalancement');
    handles.popup_Counterbalance = control(panel, 'popupmenu', [0.65 0.69 0.33 0.10], MEG.CounterbalanceLabels());
    label(panel, [0.65 0.56 0.32 0.10], 'Courbe du joystick');
    [labels, index] = joystickConversionChoices();
    handles.popup_JoystickConversion = control(panel, 'popupmenu', [0.65 0.45 0.33 0.10], labels);
    set(handles.popup_JoystickConversion, 'Value', index, 'Enable', 'off');
    handles.pushbutton_JoystickCurves = control(panel, 'pushbutton', [0.04 0.25 0.59 0.12], ...
        'Comparer les courbes du joystick');
    set(handles.pushbutton_JoystickCurves, 'Callback', ...
        @(source, ~)ADAPT.JoystickCurveTool(ancestor(source, 'figure')));
    handles.pushbutton_MEG_Run = control(panel, 'pushbutton', [0.04 0.06 0.59 0.14], ...
        'Lancer la session complete');
    set(handles.pushbutton_MEG_Run, 'Tag', 'pushbutton_MEG_Run', 'Callback', @AMEDYST_main, ...
        'BackgroundColor', [0.7 0.82 0.73]);

    % Mode d'execution et initialisation des callbacks.
    handles.uipanel_OperationMode = uibuttongroup(fig, 'Title', 'Mode', ...
        'Units', 'normalized', 'Position', [0.04 0.03 0.92 0.12], 'BackgroundColor', color, ...
            'ForegroundColor', [0.1 0.1 0.1]);
    modes = {'Acquisition', 'FastDebug', 'RealisticDebug'};
    names = {'Acquisition (attente TTL)', 'Test court (20 essais/bloc)', 'Test complet (48 essais/bloc)'};
    for i = 1:numel(modes)
        item = control(handles.uipanel_OperationMode, 'radiobutton', ...
            [0.02 + (i - 1) * 0.33 0.20 0.32 0.5], names{i});
        set(item, 'Tag', ['radiobutton_' modes{i}]);
        handles.(['radiobutton_' modes{i}]) = item;
    end

    set(handles.uipanel_OperationMode, 'SelectedObject', handles.radiobutton_Acquisition);
    guidata(fig, handles);
    handles = ADAPT.PrepareJoystickInputGUI(handles);
    guidata(fig, handles);
    ADAPT.JoystickInputCallback('refresh', handles.pushbutton_JoystickRefreshPorts, []);
    handles = guidata(fig);

    function item = control(parent, style, position, content)
        % Cree un contrôle de l'interface.
        item = uicontrol(parent, 'Style', style, 'Units', 'normalized', ...
            'Position', position, 'String', content, 'BackgroundColor', color, 'ForegroundColor', [0.1 0.1 0.1]);
        if strcmp(style, 'edit')
            set(item, 'BackgroundColor', 'white');
        end
    end

    function item = label(parent, position, content)
        % Ajoute un libelle à l'interface.
        item = control(parent, 'text', position, content);
        set(item, 'HorizontalAlignment', 'left');
    end

end

function [labels, index] = joystickConversionChoices()
    % Construit les profils proposes et l'indice du profil par défaut.
    settings = ADAPT.JoystickSettings();
    labels = arrayfun(@(gain)sprintf('Exponentielle k%g x%g', ...
        settings.ExponentialCoefficient, gain), settings.Gains, 'UniformOutput', false);
    labels{end + 1} = 'Lineaire x1';
    index = settings.GainIndex;
    if strcmp(settings.Conversion, 'Linear')
        index = numel(labels);
    end
end

function populateScreens(item, ~)
    % Charge les écrans disponibles dans le menu.
    screens = 0;
    if exist('Screen', 'file')
        try
            screens = Screen('Screens');
        catch err
            warning('MEG:ScreenList', '%s', err.message);
        end
    end

    if isempty(screens)
        screens = 0;
    end

    set(item, 'String', arrayfun(@num2str, screens(:), 'UniformOutput', false), 'Value', numel(screens));
end

function checkSubjectData(item)
    % Affiche les fichiers du participant dont l'identifiant est valide.
    id = strtrim(get(item, 'String'));
    if isempty(regexp(id, '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once'))
        errordlg('Utilisez un identifiant compose de lettres, chiffres, tirets ou underscores.');
        return
    end

    folder = fullfile(setup_AMEDYST(), 'data', id);
    if exist(folder, 'dir')
        disp(dir(folder));
    else
        fprintf('Aucune donnee pour %s.\n', id);
    end
end

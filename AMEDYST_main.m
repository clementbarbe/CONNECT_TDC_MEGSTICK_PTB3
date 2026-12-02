function AMEDYST_main(hObject, ~)
    % AMEDYST_MAIN Configure, lance et sauvegarde une session MEG complète.

    setup_AMEDYST();
    if nargin == 0
        AMEDYST_GUI();
        return;
    end

    if ~strcmp(get(hObject, 'Tag'), 'pushbutton_MEG_Run')
        error('MEG:TaskSelection', 'Utilisez Lancer la session complete.');
    end

    % Paramètres du participant et du menu.
    handles = guidata(hObject);
    id = strtrim(get(handles.edit_SubjectID, 'String'));
    if isempty(regexp(id, '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once'))
        error('MEG:SubjectID', 'Identifiant requis : lettres, chiffres, tirets ou underscores.');
    end

    if isempty(get(handles.uipanel_CursorInput, 'SelectedObject'))
        error('MEG:Input', 'Selectionnez Joystick ou Souris.');
    end

    % Configuration partagée par la session.
    global S
    S = struct('SubjectID', id, 'TimeStamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
        'TimeStampFile', datestr(now, 30), 'Environement', 'MEG', 'Verbosity', 0, ...
        'BehaviorSchemaVersion', 2);
    mode = get(get(handles.uipanel_OperationMode, 'SelectedObject'), 'Tag');
    S.OperationMode = strrep(mode, 'radiobutton_', '');
    S.Verbosity = ~strcmp(S.OperationMode, 'Acquisition');
    S.MEG = struct('Protocol', 'CONNECT_UP_TO_Date', 'ProtocolVersion', 3, ...
        'SessionType', 'full', 'Counterbalance', get(handles.popup_Counterbalance, 'Value'));
    S.Task = 'ADAPT';
    S.InputMethod = strrep(get(get(handles.uipanel_CursorInput, 'SelectedObject'), 'Tag'), 'radiobutton_', '');
    S.JoystickConnection = ADAPT.JoystickConnectionSettings(handles);
    S.xmin_ymin_xmax_ymax = sscanf(get(handles.edit_xmin_ymin_xmax_ymax, 'String'), '%f')';
    if strcmp(S.InputMethod, 'Joystick')
        ADAPT.NormalizeJoystickAxes([0 0], [0 0], S.xmin_ymin_xmax_ymax);
    end

    % Sorties de triggers et conflits de ports.
    outputs = {'Off', 'Parallel', 'Arduino', 'Both'};
    S.ParPort = outputs{get(handles.popup_TriggerOutput, 'Value')};
    if ismember(S.ParPort, {'Arduino', 'Both'}) && strcmp(S.InputMethod, 'Joystick') && ...
            strcmp(S.JoystickConnection.Transport, 'SerialPJS')
        if ispc
            triggerPort = 'COM4';
        else
            triggerPort = '/dev/ttyACM0';
        end

        if strcmpi(S.JoystickConnection.Port, triggerPort)
            error('AMEDYST:SerialPortConflict', 'Joystick et Arduino utilisent le meme port %s.', triggerPort);
        end
    end

    % Dossier de sortie et numéro du run.
    S.DataPath = fullfile(setup_AMEDYST(), 'data', id);
    if ~exist(S.DataPath, 'dir')
        [created, message] = mkdir(S.DataPath);
        if ~created
            error('MEG:DataPath', 'Creation du dossier impossible : %s', message);
        end
    end

    content = dir(S.DataPath);
    runs = regexp({content.name}, '_run(\d+)', 'tokens', 'once');
    runs = runs(~cellfun(@isempty, runs));
    last = 0;
    if ~isempty(runs)
        last = max(cellfun(@(x)str2double(x{1}), runs));
    end

    S.RunNumber = last + 1;
    S.DataFileName = sprintf('%s_%s_MEG_%s_session_CB%c_run%02d', ...
        S.TimeStampFile, id, S.OperationMode, ...
        'A' + S.MEG.Counterbalance - 1, S.RunNumber);
    S.DataFile = fullfile(S.DataPath, S.DataFileName);
    if ~isempty(dir([S.DataFile '*']))
        error('MATLAB:FileAlreadyExists', 'Des donnees existent deja pour %s.', S.DataFile);
    end

    % Paramètres du joystick et de l'affichage.
    S.Parameters = GetParameters();
    S.Parameters.ADAPT.Joystick = ADAPT.SelectedJoystickSettings(handles);
    S.Joystick.Center = [0 0];
    S.Joystick.RestHistory = struct('Block', {}, 'Trial', {}, 'Onset', {}, ...
        'Duration', {}, 'RawCenter', {}, 'SampleCount', {}, 'NormalizedRange', {});
    screens = get(handles.listbox_Screens, 'String');
    S.ScreenID = str2double(screens{get(handles.listbox_Screens, 'Value')});
    S.WindowedMode = 'Off';
    if get(handles.checkbox_WindowedScreen, 'Value')
        S.WindowedMode = 'On';
    end

    % Dépendances et fermeture automatique des ressources.
    classes = {'EventPlanning', 'EventRecorder', 'SampleRecorder', 'KbLogger'};
    missing = classes(cellfun(@(name)exist(name, 'class') ~= 8 && exist(name, 'file') == 0, classes));
    if ~isempty(missing)
        error('MEG:MissingStimTemplate', 'Classes manquantes : %s. Executez setup_StimTemplate.', ...
            strjoin(missing, ', '));
    end

    guiCleanup = ADAPT.LockJoystickGUI(handles.AMEDYST_GUI); %#ok<NASGU>
    deviceCleanup = onCleanup(@()ADAPT.JoystickDevice('close')); %#ok<NASGU>
    displayCleanup = onCleanup(@closeDisplay); %#ok<NASGU>

    % Acquisition, puis sauvegarde normale ou partielle.
    try
        if strcmp(S.InputMethod, 'Joystick')
            S.Joystick.ConnectionInfo = ADAPT.JoystickDevice('open', S.JoystickConnection);
        end

        S.ParPortMessages = Common.PrepareParPort();
        S.PTB = StartPTB();
        S = MEG.ApplyDisplayGeometry(S);
        try
            Screen('TextBounds', S.PTB.wPtr, ' ');
        catch
            sca;
            Screen('Preference', 'TextRenderer', 0);
            S.PTB = StartPTB();
            S = MEG.ApplyDisplayGeometry(S);
        end

        S.TaskData = ADAPT.Task();
        if strcmp(S.InputMethod, 'Joystick')
            S.Joystick.ConnectionInfo = ADAPT.JoystickDevice('status');
        end

        Common.CloseTriggerPorts();
        saveSession();
    catch err
        Common.CloseTriggerPorts();
        if isfield(S, 'TaskData')
            try
                saveSession();
            catch saveError
                warning('MEG:PartialExport', '%s', saveError.message);
            end
        end

        rethrow(err);
    end

    set(handles.text_LastFileName, 'String', S.DataFileName);
    assignin('base', 'S', S);
    fprintf('Session %s : %s\n', S.TaskData.SessionStatus, S.DataFile);

    function saveSession()
        % Écrit le MAT de récupération avant les exports dérivés.
        save(S.DataFile, 'S');
        if size(S.TaskData.SR.Data, 1) > 2
            dt = diff(S.TaskData.SR.Data(:, 1));
            dt = dt(dt > 0);
            if ~isempty(dt)
                S.MEG.MedianLoggedHz = 1 / median(dt);
            end
        end

        S.Stats.BehaviorByBlock = ADAPT.BehaviorSummary(S.TaskData.Trials);
        S.BehaviorSchemaVersion = 2;
        save(S.DataFile, 'S');
        ADAPT.ExportBehavior(S);
        save(fullfile(S.DataPath, 'LastS.mat'), 'S');
    end

end

function closeDisplay()
    % Ferme les sorties et restaure l'affichage après le run.
    global S
    Common.CloseTriggerPorts();
    if isfield(S, 'PTB')
        try
            sca;
            Priority(0);
            ShowCursor;
        catch
        end
    end
end

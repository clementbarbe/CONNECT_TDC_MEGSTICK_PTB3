function ExportBehavior(session)
    % EXPORTBEHAVIOR Exporte les mesures et journaux ; le MAT reste la sauvegarde source.

    data = session.TaskData;
    srD = data.SR.Data;
    srHeader = data.SR.Header;
    outD = data.OutRecorder.Data;
    outHeader = data.OutRecorder.Header;
    inD = data.InRecorder.Data;
    inHeader = data.InRecorder.Header;
    if isempty(srD)
        srD = zeros(0, numel(srHeader));
    end

    if isempty(outD)
        outD = zeros(0, numel(outHeader));
    end

    if isempty(inD)
        inD = zeros(0, numel(inHeader));
    end

    save([session.DataFile '_SR.mat'], 'srD', 'srHeader');
    save([session.DataFile '_OUT.mat'], 'outD', 'outHeader');
    save([session.DataFile '_IN.mat'], 'inD', 'inHeader');
    writetable(array2table(srD, 'VariableNames', srHeader), [session.DataFile '.csv']);
    behavior = data.Trials;
    n = height(behavior);
    behavior.SubjectID = repmat(string(session.SubjectID), n, 1);
    behavior.OperationMode = repmat(string(session.OperationMode), n, 1);
    behavior.InputMethod = repmat(string(session.InputMethod), n, 1);
    behavior.SchemaVersion = repmat(session.BehaviorSchemaVersion, n, 1);
    writetable(behavior, [session.DataFile '_behavior.csv']);
    headers = matlab.lang.makeValidName(data.RR.Header);
    writetable(cell2table(data.RR.Data, 'VariableNames', headers), ...
        [session.DataFile '_events.tsv'], 'FileType', 'text', 'Delimiter', '\t');
    writetable(session.Stats.BehaviorByBlock, [session.DataFile '_summary.csv']);
    if isfield(data, 'TriggerLog')
        writetable(data.TriggerLog, [session.DataFile '_triggers.tsv'], ...
            'FileType', 'text', 'Delimiter', '\t');
    end

    if isfield(session, 'TriggerCodebook')
        writetable(session.TriggerCodebook, [session.DataFile '_trigger_codes.tsv'], ...
            'FileType', 'text', 'Delimiter', '\t');
    end
end

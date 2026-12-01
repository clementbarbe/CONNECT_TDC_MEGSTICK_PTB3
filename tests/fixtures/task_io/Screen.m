function varargout=Screen(command,varargin)
global TaskTestIO
varargout={};
switch command
    case 'Screens', varargout={0};
    case 'TextSize', varargout={40};
    case 'DrawLines'
        TaskTestIO.CrossColor=varargin{4};
    case 'FrameOval'
        if ~isfield(TaskTestIO,'FrameOvals'), TaskTestIO.FrameOvals=0; end
        TaskTestIO.FrameOvals=TaskTestIO.FrameOvals+1;
        rect=varargin{3}; center=(rect(1:2)+rect(3:4))/2-[500 500];
        % Target diameter is 97.5 px in this 1000 px simulation; the cursor
        % and endpoint also have an outline, but are only 40 px wide.
        if norm(center)>100 && rect(3)-rect(1)>80 && rect(3)-rect(1)<200
            TaskTestIO.Peripheral=true;
            if strcmp(TaskTestIO.Mode,'wait')
                TaskTestIO.Mode='out'; TaskTestIO.Trial=TaskTestIO.Trial+1;
                TaskTestIO.OutOnset=TaskTestIO.Time;
                TaskTestIO.Target=[center(1) -center(2)];
                TaskTestIO.Rotation=0;
                if isfield(TaskTestIO,'FullSession') && TaskTestIO.FullSession
                    global S
                    plan=MEG.BuildParadigm(S.MEG.Counterbalance,S.OperationMode);
                    counts=cumsum(cell2mat(plan(:,3)));
                    row=find(TaskTestIO.Trial<=counts,1);
                    TaskTestIO.Rotation=plan{row,2};
                end
            elseif strcmp(TaskTestIO.Mode,'out') && ~isequal(varargin{2},[255 255 255])
                TaskTestIO.Mode='return'; TaskTestIO.ReturnOnset=TaskTestIO.Time;
                TaskTestIO.ReturnFrom=TaskTestIO.Input;
            end
        end
    case 'Flip'
        TaskTestIO.Time=TaskTestIO.Time+0.01;
        if ~isfield(TaskTestIO,'FrameTrace'), TaskTestIO.FrameTrace=zeros(0,6); end
        if ~isfield(TaskTestIO,'CrossColor'), TaskTestIO.CrossColor=[NaN NaN NaN]; end
        if ~isfield(TaskTestIO,'FrameOvals'), TaskTestIO.FrameOvals=0; end
        if ~isfield(TaskTestIO,'HasText'), TaskTestIO.HasText=false; end
        TaskTestIO.FrameTrace(end+1,:)=[TaskTestIO.Time TaskTestIO.FrameOvals TaskTestIO.CrossColor TaskTestIO.HasText];
        TaskTestIO.CrossColor=[NaN NaN NaN];
        TaskTestIO.FrameOvals=0; TaskTestIO.HasText=false;
        assert(TaskTestIO.Time<3000,'Test task did not terminate.');
        if TaskTestIO.FailDuringOut && strcmp(TaskTestIO.Mode,'out') && ...
                TaskTestIO.Time-TaskTestIO.OutOnset>0.15
            error('Test:SimulatedInput','Simulated acquisition failure.');
        end
        if strcmp(TaskTestIO.Mode,'return') && ...
                ~TaskTestIO.Peripheral && ~TaskTestIO.ReturnInstruction
            TaskTestIO.Mode='wait';
        end
        TaskTestIO.Peripheral=false; TaskTestIO.ReturnInstruction=false;
        varargout={TaskTestIO.Time};
end
end

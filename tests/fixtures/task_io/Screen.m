function varargout=Screen(command,varargin)
global TaskTestIO
varargout={};
switch command
    case 'Screens', varargout={0};
    case 'TextSize', varargout={40};
    case 'FrameOval'
        rect=varargin{3}; center=(rect(1:2)+rect(3:4))/2-[500 500];
        if norm(center)>100 && rect(3)-rect(1)<200
            TaskTestIO.Peripheral=true;
            if strcmp(TaskTestIO.Mode,'wait')
                TaskTestIO.Mode='out'; TaskTestIO.Trial=TaskTestIO.Trial+1;
                TaskTestIO.OutOnset=TaskTestIO.Time;
                TaskTestIO.Target=[center(1) -center(2)];
                TaskTestIO.Rotation=0;
                if isfield(TaskTestIO,'FullSession') && TaskTestIO.FullSession
                    global S
                    plan=MEG.BuildParadigm(S.MEG.Counterbalance,S.OperationMode);
                    block=max(0,ceil((TaskTestIO.Trial-4)/20));
                    TaskTestIO.Rotation=plan{block+1,2};
                end
            end
        end
    case 'Flip'
        TaskTestIO.Time=TaskTestIO.Time+0.01;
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

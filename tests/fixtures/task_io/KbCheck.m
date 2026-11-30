function [down,time,keys]=KbCheck()
global TaskTestIO
time=TaskTestIO.Time;
fullSession=isfield(TaskTestIO,'FullSession') && TaskTestIO.FullSession;
down=(~fullSession && TaskTestIO.Trial>=5 && strcmp(TaskTestIO.Mode,'wait')) || ...
    (TaskTestIO.EscapeDuringReturn && strcmp(TaskTestIO.Mode,'return') && ...
    TaskTestIO.Time-TaskTestIO.ReturnOnset>=0.18);
keys=false(1,256); keys(27)=down;
end

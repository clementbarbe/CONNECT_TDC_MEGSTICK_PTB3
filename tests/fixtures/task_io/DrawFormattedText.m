function DrawFormattedText(~,text,varargin)
global TaskTestIO
if contains(text,'Revenez') || contains(text,'Restez')
    TaskTestIO.ReturnInstruction=true;
    if TaskTestIO.Trial>0 && strcmp(TaskTestIO.Mode,'out')
        TaskTestIO.Mode='return'; TaskTestIO.ReturnOnset=TaskTestIO.Time;
        TaskTestIO.ReturnFrom=TaskTestIO.Input;
    end
end
end

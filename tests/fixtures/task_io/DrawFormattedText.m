function DrawFormattedText(~,text,varargin)
global TaskTestIO
if ~isfield(TaskTestIO,'Messages'), TaskTestIO.Messages={}; end
if ~isempty(text)
    TaskTestIO.Messages{end+1}=text;
    TaskTestIO.HasText=true;
end
end

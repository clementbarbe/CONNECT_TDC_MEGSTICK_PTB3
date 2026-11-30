function result=KbName(value)
if isnumeric(value)
    result=arrayfun(@(x)sprintf('Key%d',x),value,'UniformOutput',false);
elseif strcmp(value,'UnifyKeyNames'), result=[];
elseif strcmpi(value,'ESCAPE'), result=27;
else, result=84; end
end

function varargout = IOPort(command,varargin)
global TriggerTestIO TaskTestIO
varargout={};
switch command
    case 'OpenSerialPort'
        if TriggerTestIO.FailSerialOpen, error('Test:SerialOpen','Simulated serial open failure.'); end
        TriggerTestIO.SerialOpen=true; TriggerTestIO.SerialOpened=TriggerTestIO.SerialOpened+1;
        varargout={42,''};
    case 'Purge'
        assert(TriggerTestIO.SerialOpen,'Serial output is closed.');
    case 'Write'
        assert(TriggerTestIO.SerialOpen,'Serial output is closed.');
        TriggerTestIO.ArduinoWrites(end+1,:)=[GetSecs double(varargin{2})];
        TaskTestIO.Time=TaskTestIO.Time+TriggerTestIO.WriteDelay;
    case 'Close'
        TriggerTestIO.SerialOpen=false; TriggerTestIO.SerialClosed=TriggerTestIO.SerialClosed+1;
end
end

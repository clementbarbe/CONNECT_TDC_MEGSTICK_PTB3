function WriteParPort(code)
global TriggerTestIO TaskTestIO
assert(TriggerTestIO.ParallelOpen,'Parallel output is not open.');
TriggerTestIO.ParallelWrites(end+1,:)=[GetSecs double(code)];
TaskTestIO.Time=TaskTestIO.Time+TriggerTestIO.WriteDelay;
if code>0
    TriggerTestIO.SeenHigh=true;
    if TriggerTestIO.FailHigh || code==TriggerTestIO.FailCode
        error('Test:ParallelWrite','Simulated parallel write failure.');
    end
elseif TriggerTestIO.FailResetOnce && TriggerTestIO.SeenHigh
    TriggerTestIO.FailResetOnce=false;
    error('Test:ParallelReset','Simulated reset failure.');
end
end

function CloseParPort()
global TriggerTestIO
TriggerTestIO.ParallelOpen=false;
TriggerTestIO.Closed=TriggerTestIO.Closed+1;
end

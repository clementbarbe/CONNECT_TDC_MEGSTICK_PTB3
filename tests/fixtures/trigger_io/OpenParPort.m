function OpenParPort()
global TriggerTestIO
TriggerTestIO.Opened=TriggerTestIO.Opened+1;
TriggerTestIO.ParallelOpen=true;
end

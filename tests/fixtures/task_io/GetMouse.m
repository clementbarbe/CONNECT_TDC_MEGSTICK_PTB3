function [x,y,buttons]=GetMouse(varargin)
global TaskTestIO
xy=[0 0];
if strcmp(TaskTestIO.Mode,'out')
    age=TaskTestIO.Time-TaskTestIO.OutOnset;
    duration=0.35;
    if TaskTestIO.Trial==3, duration=0.04;
    elseif TaskTestIO.Trial==4, duration=1.2;
    elseif TaskTestIO.Trial==5, duration=Inf; end
    target=TaskTestIO.Target;
    if isfield(TaskTestIO,'Rotation')
        a=TaskTestIO.Rotation;
        target=target*[cosd(a) sind(a);-sind(a) cosd(a)];
    end
    if TaskTestIO.Trial==2
        a=25; target=target*[cosd(a) sind(a);-sind(a) cosd(a)];
    end
    xy=target*min(1.3,max(0,(age-0.25)/duration));
elseif strcmp(TaskTestIO.Mode,'return')
    age=TaskTestIO.Time-TaskTestIO.ReturnOnset;
    xy=TaskTestIO.ReturnFrom*max(0,1-max(0,age-0.1)/0.3);
end
TaskTestIO.Input=xy;
x=500+xy(1); y=500-xy(2); buttons=[0 0 0];
end

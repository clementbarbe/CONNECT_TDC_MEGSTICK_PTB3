function time = WaitSecs(varargin)
global TaskTestIO
if ischar(varargin{1}), duration=varargin{2}; else, duration=varargin{1}; end
TaskTestIO.Time=TaskTestIO.Time+duration;
time=TaskTestIO.Time;
end

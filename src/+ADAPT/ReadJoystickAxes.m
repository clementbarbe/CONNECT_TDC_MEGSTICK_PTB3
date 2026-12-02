function rawAxes = ReadJoystickAxes()
    % READJOYSTICKAXES Lit les axes bruts corrigés du sens et du repos mesure.

    global S
    if isstruct(S) && isfield(S, 'JoystickConnection')
        rawAxes = ADAPT.JoystickDevice('read');
    else
        data = joymex2('query', 0);
        rawAxes = [double(data.axes(1)), -double(data.axes(2))];
    end
end

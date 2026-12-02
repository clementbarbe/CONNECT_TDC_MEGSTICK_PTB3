function Parameters = GetParameters()
    % GETPARAMETERS Definit les paramètres communs de la tâche MEG.

    Parameters.Video.ScreenBackgroundColor = [50 50 50];
    Parameters.Text.SizeRatio = 0.10;
    Parameters.Text.Font = 'Arial';
    Parameters.Text.Color = [128 128 128];
    Parameters.ADAPT.Circle = struct('DimensionRatio', 0.80, 'WidthRatio', 0.01, ...
        'FrameColor', [255 255 255], 'DiskColor', [50 50 50], 'ValueColor', [0 0 0]);
    Parameters.ADAPT.Target = struct('DimensionRatio', 0.09, 'DiameterMultiplier', 1.5, ...
        'WidthRatio', 0.10, 'FrameColor', [255 255 255], ...
        'DiskColor', [50 50 50], 'ValueColor', [255 215 0]);
    Parameters.ADAPT.Cursor = struct('DimensionRatio', 0.04, ...
        'DiskColor', [255 255 255], 'FrameColor', [0 0 0]);
    Parameters.ADAPT.Cross = struct('ScreenRatio', 0.05, 'lineWidthRatio', 0.05, ...
        'Color', [255 255 255]);
    Parameters.ADAPT.Joystick = ADAPT.JoystickSettings();
    KbName('UnifyKeyNames');
    if isunix && ~ismac
        ttl = 't';
    else
        ttl = '5%';
    end

    Parameters.Keybinds.TTL_t_ASCII = KbName(ttl);
    Parameters.Keybinds.Stop_Escape_ASCII = KbName('ESCAPE');
    % The joystick task has no finger-response condition.
    Parameters.Fingers = struct('All', [], 'Names', {{}});
end

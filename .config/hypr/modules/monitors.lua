------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor {
    output = '',
    mode = 'preferred',
    position = 'auto',
    scale = 'auto',
}
hl.monitor {
    output = 'DP-4',
    mode = '3840x2160@143.99Hz',
    position = 'auto',
    -- scale = '1.67',
    scale = '2',
}
hl.monitor {
    output = 'HDMI-A-3',
    mode = '3840x2160@143.99Hz',
    position = 'auto',
    scale = '1.67',
    -- scale = '2',
    -- bitdepth = 10,
    cm = 'srgb',
    -- sdr_eotf = 'gamma22',
    -- vrr = 0,
}
hl.monitor {
    output = 'HDMI-A-1',
    mode = '3840x2160@143.99Hz',
    position = 'auto',
    scale = '1.67',
}

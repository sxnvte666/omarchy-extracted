-- Gentoo port: upstream's default/hypr/apps/webcam-overlay.lua with o.window() written as
-- hl.window_rule(), for configs that don't load Omarchy's Hyprland files. Load it from your
-- hyprland.lua with pcall(dofile, "<repo>/port/hypr/webcam-overlay.lua") to use screen
-- recording with webcam.
-- The 8:9 portrait presets scale from monitor height so they occupy the same
-- share of anything from a 1080p monitor to a scaled 6K display.
hl.window_rule({ match = { class = "^WebcamOverlay-small$" },
  size = { "(monitor_h*4/25)", "(monitor_h*9/50)" },
  move = { "(monitor_w-monitor_h*4/25-40)", "(monitor_h-monitor_h*9/50-40)" },
})
hl.window_rule({ match = { class = "^WebcamOverlay-medium$" },
  size = { "(monitor_h*2/9)", "(monitor_h/4)" },
  move = { "(monitor_w-monitor_h*2/9-40)", "(monitor_h-monitor_h/4-40)" },
})
hl.window_rule({ match = { class = "^WebcamOverlay-large$" },
  size = { "(monitor_h*3/10)", "(monitor_h*27/80)" },
  move = { "(monitor_w-monitor_h*3/10-40)", "(monitor_h-monitor_h*27/80-40)" },
})

-- The dedicated app id keeps this out of the generic centered floating rules,
-- so the camera appears at its final corner position.
hl.window_rule({ match = { class = "^WebcamOverlay-(small|medium|large)$", title = "^WebcamOverlay$" },
  float = true,
  pin = true,
  no_initial_focus = true,
  no_dim = true,
})

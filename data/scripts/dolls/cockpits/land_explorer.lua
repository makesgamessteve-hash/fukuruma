-- The Land Explorer's helm (add-detailed-cockpits design): the bridge of a walking city. Engine telegraphs give the
-- legs their orders, a steering lever turns the city, a radar, the eight legs' status board, the Walkers' bay lamps.
return {
  { "radar", on = "panel", at = { -3.5, -0.25 }, r = 0.2, seed = 2 },
  { "gauge", on = "panel", at = { -3.0, -0.25 }, r = 0.13, bind = "speed" },
  { "gauge", on = "panel", at = { -2.65, -0.25 }, r = 0.12, bind = "heading", color = { 0.3, 0.8, 1 } },
  { "annunciator", on = "panel", at = { -1.9, -0.25 }, rows = 2, cols = 4, tile = 0.09, seed = 4 },
  { "bars", on = "panel", at = { -1.2, -0.25 }, cols = 4, count = 9, bind = { "speed", "throttle", "track_left", "track_right" } },
  { "buttons", on = "panel", at = { -0.45, -0.25 }, rows = 3, cols = 8, seed = 6 },
  { "lamps", on = "panel", at = { 0.3, -0.25 }, count = 2, bind = "hold:walker", color = { 0.3, 0.8, 1 }, pitch = 0.1 },
  { "lamps", on = "panel", at = { 0.6, -0.25 }, count = 1, bind = "steep", color = { 1, 0.24, 0.18 }, pitch = 0.1 },
  { "annunciator", on = "panel", at = { 1.3, -0.25 }, rows = 3, cols = 6, seed = 9 },
  { "gauge", on = "panel", at = { 2.1, -0.25 }, r = 0.12, bind = "throttle", centred = true },
  { "buttons", on = "panel", at = { 2.85, -0.25 }, rows = 3, cols = 9, seed = 10 },
  { "gauge", on = "panel", at = { 3.55, -0.25 }, r = 0.13, bind = "turn", centred = true, color = { 0.3, 0.8, 1 } },
  { "lamps", on = "shield", at = { 0, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  -- the pedestal: two engine telegraphs, the steering lever, switches and buttons
  { "telegraph", on = "pedestal", at = { 0.2, -0.6 } },
  { "telegraph", on = "pedestal", at = { -0.2, -0.6 } },
  { "lever", on = "pedestal", at = { 0, 0.45 }, bind = "turn", length = 0.3, colors = { { 0.3, 0.8, 1 } } },
  { "buttons", on = "pedestal", at = { 0, -0.05 }, rows = 3, cols = 5, seed = 12 },
  { "switches", on = "pedestal", at = { 0, 0.95 }, count = 8, guards = 4, seed = 3 },
  -- the side consoles: keyboards, knobs, a chart monitor and buttons
  { "keyboard", on = "left", at = { 0, -0.6 } },
  { "knobs", on = "left", at = { 0, -0.1 }, count = 4, seed = 5 },
  { "monitor", on = "left", at = { 0, 0.55 }, w = 0.7, h = 0.45, show = "map" },
  { "buttons", on = "left", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 14 },
  { "keyboard", on = "right", at = { 0, -0.6 } },
  { "switches", on = "right", at = { 0, -0.1 }, count = 8, seed = 7 },
  { "monitor", on = "right", at = { 0, 0.55 }, w = 0.7, h = 0.45, show = "chart", seed = 3 },
  { "buttons", on = "right", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 15 },
  -- overhead: two rows of breakers, switches and the lamps
  { "breakers", on = "overhead", at = { 0, 0.55 }, rows = 3, cols = 18, seed = 2 },
  { "breakers", on = "overhead", at = { 0, 0.15 }, rows = 2, cols = 18, seed = 3 },
  { "switches", on = "overhead", at = { -0.55, -0.3 }, count = 8, seed = 16 },
  { "switches", on = "overhead", at = { 0.55, -0.3 }, count = 8, guards = 2, seed = 17 },
  { "annunciator", on = "overhead", at = { 0, -0.65 }, rows = 1, cols = 10, seed = 8 },
}

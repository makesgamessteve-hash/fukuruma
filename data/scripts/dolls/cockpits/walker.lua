-- The Walker's cab (add-detailed-cockpits design): a mech cab. Twin sticks drive the legs on each side (both forward
-- to walk, apart to turn), pedals, a gait lever, the legs' status, a slope lamp; arm controls on the right.
return {
  -- the main panel's lower band: speed and heading, the legs' status, the track bars, the slope lamp
  { "gauge", on = "panel", at = { -1.95, -0.25 }, r = 0.13, bind = "speed" },
  { "gauge", on = "panel", at = { -1.6, -0.25 }, r = 0.1, bind = "heading", color = { 0.3, 0.8, 1 } },
  { "lamps", on = "panel", at = { -1.25, -0.25 }, count = 1, bind = "steep", color = { 1, 0.24, 0.18 }, pitch = 0.12 },
  { "annunciator", on = "panel", at = { -0.55, -0.25 }, rows = 2, cols = 6, seed = 3 },
  { "bars", on = "panel", at = { 0.15, -0.25 }, cols = 2, count = 9, bind = { "track_left", "track_right" } },
  { "buttons", on = "panel", at = { 0.85, -0.25 }, rows = 3, cols = 8, seed = 5 },
  { "gauge", on = "panel", at = { 1.6, -0.25 }, r = 0.1, bind = "throttle", centred = true },
  { "gauge", on = "panel", at = { 1.95, -0.25 }, r = 0.12, bind = "turn", centred = true, color = { 0.3, 0.8, 1 } },
  { "lamps", on = "shield", at = { -1.0, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  { "lamps", on = "shield", at = { 1.0, 0 }, count = 1, bind = "steep", color = { 1, 0.24, 0.18 }, pitch = 0.1 },
  -- the pedestal: the gait lever, switches, knobs and buttons
  { "lever", on = "pedestal", at = { 0, 0.35 }, bind = "throttle", colors = { { 0.95, 0.75, 0.15 } } },
  { "buttons", on = "pedestal", at = { 0, -0.2 }, rows = 3, cols = 5, seed = 9 },
  { "knobs", on = "pedestal", at = { 0, -0.6 }, count = 3, seed = 2 },
  { "switches", on = "pedestal", at = { 0, 0.72 }, count = 8, guards = 4, seed = 4 },
  -- the side consoles: a stick for each side's legs, knobs, switches, buttons; the arm joysticks on the right
  { "stick", on = "left", at = { 0, 0.45 }, bind = "track_left", side = "zero" },
  { "knobs", on = "left", at = { 0, -0.9 }, count = 4, seed = 6 },
  { "buttons", on = "left", at = { 0, -0.4 }, rows = 4, cols = 5, seed = 11 },
  { "switches", on = "left", at = { 0, 1.0 }, count = 7, seed = 8 },
  { "stick", on = "right", at = { 0, 0.45 }, bind = "track_right", side = "zero" },
  { "stick", on = "right", at = { -0.2, -0.95 }, length = 0.12, bind = "zero", side = "zero" },
  { "stick", on = "right", at = { 0.2, -0.95 }, length = 0.12, bind = "zero", side = "zero" },
  { "buttons", on = "right", at = { 0, -0.45 }, rows = 3, cols = 6, seed = 13 },
  { "switches", on = "right", at = { 0, 1.0 }, count = 7, guards = 3, seed = 12 },
  -- overhead: breakers, switch rows, a row of lamps; pedals on the floor
  { "breakers", on = "overhead", at = { 0, 0.45 }, rows = 3, cols = 16, seed = 1 },
  { "switches", on = "overhead", at = { -0.5, -0.05 }, count = 8, seed = 14 },
  { "switches", on = "overhead", at = { 0.5, -0.05 }, count = 8, guards = 4, seed = 15 },
  { "annunciator", on = "overhead", at = { 0, -0.5 }, rows = 1, cols = 8, seed = 7 },
  { "pedals", on = "floor", at = { 0, 0 } },
}

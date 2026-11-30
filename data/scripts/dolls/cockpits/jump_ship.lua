-- The Jump Ship's command bridge (add-detailed-cockpits design): the command seat's armrest consoles (the throttle on
-- the left, a stick on the right), the helm panel, the jump drive's guarded lever with its charge, the station rack
-- board (a lamp for each of the twenty bays, lit for each station aboard) and the Drop Ship hangar lamp.
return {
  { "radar", on = "panel", at = { -5.75, -0.25 }, r = 0.2, seed = 7, rate = 0.8 },
  { "gauge", on = "panel", at = { -5.2, -0.25 }, r = 0.13, bind = "speed" },
  { "gauge", on = "panel", at = { -4.82, -0.25 }, r = 0.12, bind = "heading", color = { 0.3, 0.8, 1 } },
  { "bars", on = "panel", at = { -4.1, -0.25 }, cols = 6, count = 9, bind = { "charge", "charge", "charge", "speed", "charge", "charge" }, color = { 0.7, 0.4, 1 } },
  { "annunciator", on = "panel", at = { -3.1, -0.25 }, rows = 3, cols = 8, seed = 14 },
  { "buttons", on = "panel", at = { -1.95, -0.25 }, rows = 3, cols = 10, seed = 21 },
  { "horizon", on = "panel", at = { -1.15, -0.25 }, r = 0.14 },
  { "monitor", on = "panel", at = { -0.25, -0.25 }, w = 1.2, h = 0.36, show = "map" },
  { "monitor", on = "panel", at = { 1.05, -0.25 }, w = 1.0, h = 0.36, show = "chart", seed = 8 },
  { "lamps", on = "panel", at = { 2.0, -0.25 }, count = 20, cols = 10, pitch = 0.07, bind = "hold:space_station", color = { 0.3, 0.8, 1 } },
  { "lamps", on = "panel", at = { 2.6, -0.25 }, count = 1, bind = "hold:drop_ship", color = { 1, 0.66, 0.2 }, pitch = 0.12 },
  { "annunciator", on = "panel", at = { 3.4, -0.25 }, rows = 3, cols = 8, seed = 15 },
  { "buttons", on = "panel", at = { 4.55, -0.25 }, rows = 3, cols = 10, seed = 22 },
  { "gauge", on = "panel", at = { 5.35, -0.25 }, r = 0.13, bind = "turn", centred = true, color = { 0.3, 0.8, 1 } },
  { "radar", on = "panel", at = { 5.9, -0.25 }, r = 0.18, seed = 9, rate = 0.5 },
  { "lamps", on = "shield", at = { -1.5, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  { "annunciator", on = "shield", at = { 1.5, 0 }, rows = 1, cols = 6, seed = 16 },
  -- the pedestal: the jump drive's lever in its cage, a keyboard, buttons, switches
  { "jump_lever", on = "pedestal", at = { 0, -1.3 } },
  { "keyboard", on = "pedestal", at = { 0, 1.0 } },
  { "buttons", on = "pedestal", at = { 0, 0.35 }, rows = 4, cols = 6, seed = 23 },
  { "switches", on = "pedestal", at = { 0, -0.25 }, count = 9, guards = 3, seed = 24 },
  { "knobs", on = "pedestal", at = { 0, -0.7 }, count = 4, seed = 25 },
  -- the command seat's armrest consoles
  { "lever", on = "left", at = { 0, 0.5 }, bind = "throttle", colors = { { 0.7, 0.4, 1 } } },
  { "buttons", on = "left", at = { 0, -0.25 }, rows = 4, cols = 6, seed = 26 },
  { "knobs", on = "left", at = { 0, -0.85 }, count = 4, seed = 27 },
  { "switches", on = "left", at = { 0, 1.05 }, count = 8, guards = 4, seed = 28 },
  { "stick", on = "right", at = { 0, 0.5 }, bind = "zero", side = "turn" },
  { "buttons", on = "right", at = { 0, -0.25 }, rows = 4, cols = 6, seed = 29 },
  { "keyboard", on = "right", at = { 0, -0.85 }, cols = 10 },
  { "switches", on = "right", at = { 0, 1.05 }, count = 8, seed = 30 },
  -- overhead
  { "breakers", on = "overhead", at = { 0, 0.6 }, rows = 3, cols = 22, seed = 8 },
  { "breakers", on = "overhead", at = { 0, 0.22 }, rows = 2, cols = 22, seed = 9 },
  { "switches", on = "overhead", at = { -0.6, -0.2 }, count = 9, guards = 3, seed = 31 },
  { "switches", on = "overhead", at = { 0.6, -0.2 }, count = 9, seed = 32 },
  { "annunciator", on = "overhead", at = { 0, -0.62 }, rows = 2, cols = 12, seed = 17 },
}

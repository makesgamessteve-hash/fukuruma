-- The Space Station's operations deck (add-detailed-cockpits design): station-keeping twin sticks, the guarded
-- bay-door lever and the Drop Ship bay lamp, a traffic radar, orbit and attitude displays, comms keyboards, power.
return {
  { "radar", on = "panel", at = { -3.95, -0.25 }, r = 0.2, seed = 5, rate = 1.2 },
  { "gauge", on = "panel", at = { -3.4, -0.25 }, r = 0.13, bind = "altitude" },
  { "horizon", on = "panel", at = { -3.0, -0.25 }, r = 0.13 },
  { "gauge", on = "panel", at = { -2.6, -0.25 }, r = 0.12, bind = "heading", color = { 0.3, 0.8, 1 } },
  { "bars", on = "panel", at = { -1.95, -0.25 }, cols = 5, count = 9, bind = { "charge", "charge", "speed", "charge", "charge" } },
  { "annunciator", on = "panel", at = { -1.1, -0.25 }, rows = 3, cols = 6, seed = 8 },
  { "buttons", on = "panel", at = { -0.2, -0.25 }, rows = 3, cols = 9, seed = 2 },
  { "lamps", on = "panel", at = { 0.55, -0.25 }, count = 1, bind = "hold:drop_ship", color = { 0.3, 0.8, 1 }, pitch = 0.12 },
  { "monitor", on = "panel", at = { 1.35, -0.25 }, w = 0.9, h = 0.36, show = "map" },
  { "annunciator", on = "panel", at = { 2.4, -0.25 }, rows = 3, cols = 6, seed = 12 },
  { "buttons", on = "panel", at = { 3.35, -0.25 }, rows = 3, cols = 9, seed = 4 },
  { "gauge", on = "panel", at = { 4.05, -0.25 }, r = 0.12, bind = "speed" },
  { "lamps", on = "shield", at = { 0, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  -- the pedestal: the bay doors' guarded lever, a keyboard, switches and buttons
  { "jump_lever", on = "pedestal", at = { 0, -0.95 }, bind = "zero", charge = "hold:drop_ship" },
  { "keyboard", on = "pedestal", at = { 0, 0.25 } },
  { "buttons", on = "pedestal", at = { 0, -0.35 }, rows = 3, cols = 5, seed = 9 },
  { "switches", on = "pedestal", at = { 0, 0.95 }, count = 8, guards = 4, seed = 10 },
  -- the side consoles: station-keeping sticks, comms keyboards, knobs
  { "stick", on = "left", at = { 0, 0.5 }, bind = "throttle", side = "zero", length = 0.22 },
  { "keyboard", on = "left", at = { 0, -0.5 } },
  { "knobs", on = "left", at = { 0, -1.0 }, count = 4, seed = 11 },
  { "buttons", on = "left", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 18 },
  { "stick", on = "right", at = { 0, 0.5 }, bind = "zero", side = "turn", length = 0.22 },
  { "keyboard", on = "right", at = { 0, -0.5 } },
  { "switches", on = "right", at = { 0, -1.0 }, count = 8, seed = 19 },
  { "buttons", on = "right", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 20 },
  -- overhead
  { "breakers", on = "overhead", at = { 0, 0.55 }, rows = 4, cols = 18, seed = 7 },
  { "switches", on = "overhead", at = { -0.55, -0.1 }, count = 8, guards = 4, seed = 21 },
  { "switches", on = "overhead", at = { 0.55, -0.1 }, count = 8, seed = 22 },
  { "annunciator", on = "overhead", at = { 0, -0.55 }, rows = 2, cols = 10, seed = 13 },
}

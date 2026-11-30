-- The Drop Ship's cockpit (add-detailed-cockpits design): compact, for entry and descent. A side stick on the right,
-- the throttle on the left, the landing-gear lever, descent and altitude, the heat shield's temperatures, the cargo
-- clamp lamp for its Continental Explorer, and switch panels on every side.
return {
  { "gauge", on = "panel", at = { -1.75, -0.25 }, r = 0.13, bind = "climb", centred = true },
  { "gauge", on = "panel", at = { -1.38, -0.25 }, r = 0.12, bind = "altitude" },
  { "horizon", on = "panel", at = { -1.0, -0.25 }, r = 0.13 },
  { "bars", on = "panel", at = { -0.5, -0.25 }, cols = 3, count = 9, bind = { "speed", "speed", "speed" }, color = { 1, 0.66, 0.2 } },
  { "annunciator", on = "panel", at = { 0.2, -0.25 }, rows = 3, cols = 5, seed = 6 },
  { "lamps", on = "panel", at = { 0.85, -0.25 }, count = 1, bind = "hold:continental_explorer", color = { 1, 0.66, 0.2 }, pitch = 0.12 },
  { "gauge", on = "panel", at = { 1.2, -0.25 }, r = 0.11, bind = "speed" },
  { "buttons", on = "panel", at = { 1.65, -0.25 }, rows = 3, cols = 6, seed = 3 },
  { "lamps", on = "shield", at = { -0.8, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  { "annunciator", on = "shield", at = { 0.8, 0 }, rows = 1, cols = 4, seed = 9 },
  -- the pedestal: the gear lever, switches, knobs, buttons
  { "lever", on = "pedestal", at = { 0.2, 0.45 }, bind = "zero", length = 0.18, colors = { { 0.92, 0.94, 0.96 } } },
  { "switches", on = "pedestal", at = { -0.1, 0.45 }, count = 4, guards = 2, seed = 5 },
  { "buttons", on = "pedestal", at = { 0, -0.05 }, rows = 3, cols = 5, seed = 7 },
  { "knobs", on = "pedestal", at = { 0, -0.5 }, count = 3, seed = 4 },
  { "switches", on = "pedestal", at = { 0, 0.72 }, count = 8, seed = 11 },
  -- the side consoles: the throttle on the left, the side stick on the right
  { "lever", on = "left", at = { 0, 0.4 }, bind = "throttle", colors = { { 0.2, 0.22, 0.25 } } },
  { "buttons", on = "left", at = { 0, -0.35 }, rows = 4, cols = 5, seed = 12 },
  { "knobs", on = "left", at = { 0, -0.85 }, count = 4, seed = 8 },
  { "switches", on = "left", at = { 0, 1.0 }, count = 7, guards = 3, seed = 13 },
  { "stick", on = "right", at = { 0, 0.4 }, bind = "lift", side = "turn" },
  { "buttons", on = "right", at = { 0, -0.35 }, rows = 4, cols = 5, seed = 14 },
  { "switches", on = "right", at = { 0, -0.85 }, count = 7, seed = 15 },
  { "switches", on = "right", at = { 0, 1.0 }, count = 7, guards = 2, seed = 16 },
  -- overhead and floor
  { "breakers", on = "overhead", at = { 0, 0.5 }, rows = 3, cols = 14, seed = 6 },
  { "switches", on = "overhead", at = { -0.45, 0 }, count = 7, guards = 3, seed = 17 },
  { "switches", on = "overhead", at = { 0.45, 0 }, count = 7, seed = 18 },
  { "annunciator", on = "overhead", at = { 0, -0.45 }, rows = 2, cols = 7, seed = 12 },
  { "pedals", on = "floor", at = { 0, 0 } },
}

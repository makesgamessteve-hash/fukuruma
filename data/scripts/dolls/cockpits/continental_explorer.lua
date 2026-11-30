-- The Continental Explorer's flight deck (add-detailed-cockpits design): a heavy aircraft. A yoke, a throttle quadrant
-- of four, rudder pedals, a head-up display, the attitude display, altimeter, airspeed and climb, the lift engines'
-- bars, master caution, the Land Explorers' bay lamps and a full overhead.
return {
  { "yoke", on = "panel", at = { 0, -0.38 } },
  { "horizon", on = "panel", at = { -0.55, -0.24 }, r = 0.15 },
  { "gauge", on = "panel", at = { -0.95, -0.24 }, r = 0.13, bind = "altitude" },
  { "gauge", on = "panel", at = { -1.3, -0.24 }, r = 0.12, bind = "speed" },
  { "gauge", on = "panel", at = { 0.55, -0.24 }, r = 0.13, bind = "climb", centred = true },
  { "gauge", on = "panel", at = { 0.92, -0.24 }, r = 0.12, bind = "heading", color = { 0.3, 0.8, 1 } },
  { "bars", on = "panel", at = { 1.5, -0.24 }, cols = 4, count = 9, bind = { "throttle", "throttle", "throttle", "throttle" } },
  { "annunciator", on = "panel", at = { 2.35, -0.24 }, rows = 3, cols = 6, seed = 5 },
  { "buttons", on = "panel", at = { -2.05, -0.24 }, rows = 3, cols = 8, seed = 7 },
  { "radar", on = "panel", at = { -2.95, -0.24 }, r = 0.2, seed = 4 },
  { "lamps", on = "panel", at = { 3.1, -0.24 }, count = 2, bind = "hold:land_explorer", color = { 0.3, 0.8, 1 }, pitch = 0.1 },
  { "buttons", on = "panel", at = { 3.85, -0.24 }, rows = 3, cols = 8, seed = 8 },
  { "hud", on = "shield", at = { 0, -0.05 }, w = 0.7, h = 0.45 },
  { "annunciator", on = "shield", at = { -1.2, 0 }, rows = 1, cols = 4, seed = 2 },
  { "lamps", on = "shield", at = { 1.2, 0 }, count = 1, bind = "auto", pitch = 0.1 },
  -- the pedestal: the throttle quadrant, the lift levers, switches, knobs and buttons
  { "lever", on = "pedestal", at = { 0, 0.5 }, count = 4, bind = "throttle", colors = { { 0.2, 0.22, 0.25 }, { 0.2, 0.22, 0.25 }, { 0.2, 0.22, 0.25 }, { 0.2, 0.22, 0.25 } } },
  { "lever", on = "pedestal", at = { 0, -0.05 }, count = 2, bind = "lift", colors = { { 0.3, 0.8, 1 }, { 0.3, 0.8, 1 } } },
  { "knobs", on = "pedestal", at = { 0, -0.55 }, count = 3, seed = 3 },
  { "buttons", on = "pedestal", at = { 0, -0.95 }, rows = 3, cols = 5, seed = 13 },
  { "switches", on = "pedestal", at = { 0, 1.05 }, count = 8, guards = 4, seed = 6 },
  -- the side consoles: keyboards, knobs, monitors, buttons
  { "keyboard", on = "left", at = { 0, -0.7 } },
  { "monitor", on = "left", at = { 0, 0.1 }, w = 0.7, h = 0.45, show = "map" },
  { "knobs", on = "left", at = { 0, 0.65 }, count = 4, seed = 9 },
  { "buttons", on = "left", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 16 },
  { "keyboard", on = "right", at = { 0, -0.7 } },
  { "monitor", on = "right", at = { 0, 0.1 }, w = 0.7, h = 0.45, show = "chart", seed = 6 },
  { "switches", on = "right", at = { 0, 0.65 }, count = 8, guards = 3, seed = 10 },
  { "buttons", on = "right", at = { 0, 1.05 }, rows = 3, cols = 6, seed = 17 },
  -- overhead: breakers, switches, lamps; pedals on the floor
  { "breakers", on = "overhead", at = { 0, 0.6 }, rows = 3, cols = 20, seed = 4 },
  { "breakers", on = "overhead", at = { 0, 0.22 }, rows = 2, cols = 20, seed = 5 },
  { "switches", on = "overhead", at = { -0.6, -0.2 }, count = 9, guards = 3, seed = 18 },
  { "switches", on = "overhead", at = { 0.6, -0.2 }, count = 9, seed = 19 },
  { "annunciator", on = "overhead", at = { 0, -0.6 }, rows = 2, cols = 10, seed = 11 },
  { "pedals", on = "floor", at = { 0, 0 } },
}

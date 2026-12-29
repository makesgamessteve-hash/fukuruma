-- The Drop Ship (12 km): the carrier that takes a Continental Explorer between a station and the sky of its planet,
-- and the Commander between dolls where there is no teleporter. A ball big enough to hold a Continental Explorer
-- (7 km across), with an armoured belt, small fins, huge engines and huge hangar bay doors in its flanks and belly.
local HULL, PANEL, DARK, DOOR = { 0.9, 0.91, 0.93 }, { 0.7, 0.74, 0.8 }, { 0.38, 0.4, 0.45 }, { 0.52, 0.55, 0.6 }
local GLOW, WINDOW, NAV_R, NAV_G = { 0.45, 0.8, 1 }, { 1, 0.94, 0.82 }, { 1, 0.15, 0.1 }, { 0.2, 1, 0.3 }
return {
  id = "drop_ship", model = "models/drop_ship.glb", name = "Drop Ship", size_m = 12000, place = "sky", offset = { 16000, 0, 0 },
  -- docked in a hangar (interior.lua): how far its origin stands over the floor, where its boarding lift goes up (z from its
  -- centre), how high its hull starts there and its door is (m over the floor)
  dock = { rise = 0, z = 400, under = 1307, gate = 1312 },
  carries = { continental_explorer = 1 },
  -- its upper half lifts at the belt (the model's clip "open") for its cargo: where that stands in the hold, and how high it
  -- goes to leave over the engines (m, both its own origin over the Drop Ship's)
  lid = { hold = 4556, over = 9308 },
  sensors = { range = 2e5, resolution = 20, kinds = { "thermal", "EM", "seismic" } },
  seat = { 0, 0.48, 0.3 }, roughness = 0.35, metalness = 0.6, -- (just in front of the ball: nothing ahead of the eye)
  cockpit = { width = 10, height = 4.4, depth = 7, posts = 2, screens = 2, color = { 0.8, 0.82, 0.85 },
    instruments = require("dolls.cockpits.drop_ship") },
  controller = { kind = "flight", speed = 220, accel = 18, turn = 0.15, climb = 120, min_altitude = 4000 },
  style = { livery = 0.0 }, -- (interior/style.lua: the Makers' shell with people's fittings)
  hull = {
    -- the ball and its armoured belt
    { "ball", at = { 0, 0.4, 0 }, r = 0.3, sides = 24, color = HULL },
    { "torus", at = { 0, 0.4, 0 }, axis = "y", r = 0.3, tube = 0.022, sides = 8, segments = 40, color = PANEL },
    { "torus", at = { 0, 0.4, 0 }, axis = "z", r = 0.3, tube = 0.012, sides = 6, segments = 40, color = PANEL },
    { "greebles", at = { 0, 0.69, -0.04 }, size = { 0.18, 0.18 }, count = 24, height = 0.015, seed = 61, color = PANEL },
    -- the bridge's window band under the seat, and nav lights on the belt
    { "taper", at = { 0, 0.445, 0.27 }, size = { 0.16, 0.03, 0.05 }, top = { 0.14, 0.03 }, shift = { 0, -0.01 }, color = DARK },
    { "box", at = { 0, 0.445, 0.294 }, size = { 0.12, 0.01, 0.004 }, color = WINDOW, glow = true },
    { "ball", at = { 0.322, 0.4, 0 }, r = 0.012, color = NAV_G, glow = true },
    { "ball", at = { -0.322, 0.4, 0 }, r = 0.012, color = NAV_R, glow = true },
    -- huge hangar bay doors in both flanks, framed in lights
    { "box", at = { 0.27, 0.4, -0.02 }, size = { 0.07, 0.26, 0.3 }, color = DOOR, mirror = true },
    { "box", at = { 0.307, 0.31, -0.02 }, size = { 0.004, 0.006, 0.3 }, color = DARK, mirror = true, array = { 4, { 0, 0.06, 0 } } }, -- (door seams)
    { "box", at = { 0.307, 0.53, -0.02 }, size = { 0.006, 0.008, 0.3 }, color = GLOW, glow = true, mirror = true, array = { 2, { 0, -0.26, 0 } } },
    -- and a huge bay door in the belly, the ramp down to the ground
    { "taper", at = { 0, 0.13, 0.0 }, size = { 0.3, 0.05, 0.32 }, top = { 0.4, 0.42 }, color = DOOR },
    { "box", at = { 0, 0.104, 0.0 }, size = { 0.26, 0.004, 0.28 }, color = DARK },
    { "box", at = { 0, 0.1, 0.15 }, size = { 0.28, 0.006, 0.01 }, color = GLOW, glow = true, array = { 2, { 0, 0, -0.3 } } },
    -- small fins
    { "taper", at = { 0.14, 0.69, -0.16 }, size = { 0.02, 0.08, 0.1 }, top = { 0.01, 0.05 }, shift = { 0.02, -0.03 }, color = PANEL, mirror = true },
    { "taper", at = { 0.2, 0.18, -0.18 }, size = { 0.02, 0.07, 0.1 }, top = { 0.01, 0.05 }, shift = { 0.03, -0.03 }, color = PANEL, mirror = true },
    -- huge engines: two nacelles on short pylons and a big central engine, all glowing
    { "strut", from = { 0.2, 0.42, -0.18 }, to = { 0.36, 0.42, -0.24 }, size = { 0.08, 0.06 }, color = DARK, mirror = true },
    { "lathe", at = { 0.4, 0.42, -0.28 }, stations = { { 0.16, 0.06 }, { 0.12, 0.11 }, { -0.12, 0.13 }, { -0.2, 0.15 } }, sides = 16, color = PANEL, mirror = true },
    { "torus", at = { 0.4, 0.42, -0.42 }, axis = "z", r = 0.14, tube = 0.015, sides = 6, segments = 20, color = DARK, mirror = true },
    { "lathe", at = { 0.4, 0.42, -0.481 }, stations = { { 0, 0.13 }, { 0.002, 0.11 } }, sides = 16, color = GLOW, glow = true, mirror = true },
    { "lathe", at = { 0, 0.4, -0.3 }, stations = { { 0.06, 0.14 }, { -0.04, 0.17 }, { -0.12, 0.19 } }, sides = 18, color = DARK },
    { "lathe", at = { 0, 0.4, -0.421 }, stations = { { 0, 0.17 }, { 0.002, 0.15 } }, sides = 18, color = GLOW, glow = true },
    -- landing legs
    { "strut", from = { 0.18, 0.2, 0.14 }, to = { 0.26, 0.02, 0.2 }, size = { 0.025, 0.025 }, color = DARK, mirror = true },
    { "strut", from = { 0.18, 0.2, -0.14 }, to = { 0.26, 0.02, -0.2 }, size = { 0.025, 0.025 }, color = DARK, mirror = true },
    { "taper", at = { 0.26, 0.01, 0.2 }, size = { 0.07, 0.02, 0.07 }, top = { 0.04, 0.04 }, color = DARK, mirror = true },
    { "taper", at = { 0.26, 0.01, -0.2 }, size = { 0.07, 0.02, 0.07 }, top = { 0.04, 0.04 }, color = DARK, mirror = true },
  },
}

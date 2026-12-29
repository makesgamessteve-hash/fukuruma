-- The Jump Ship (220 km): a carrier parked in high orbit (doll-nesting spec). Twenty Space Stations ride folded in
-- four racks of five bays round a cross-shaped keel, one for each world it may survey; the Drop Ship rides in the
-- bow's hangar under the bridge; the jump ring and the engines are at the stern. Its people live in the keel (the
-- Keel Line, jump-ship-interior spec): the cradle frames are rings with window bands, lit strips of windows run along
-- the spine, and the bridge is the Crown, a glass dome on top of the bow tower. Bays are in the hull's units (its
-- length): bays[kind] = {size = the bay's inner box, turn = "y_to_z" (the doll lies along the ship), at = centres,
-- shown = open to space (chain.draw draws what rides in it)}.
local HULL, PANEL, DARK = { 0.9, 0.91, 0.93 }, { 0.7, 0.73, 0.78 }, { 0.38, 0.4, 0.45 }
local RING, ENGINE, WINDOW, BEACON = { 0.95, 0.6, 0.25 }, { 0.5, 0.75, 1 }, { 1, 0.94, 0.82 }, { 1, 0.25, 0.15 }
local BAY_X, BAY_Y, BAY_Z = 0.052, 0.0505, { 0.36, 0.21, 0.06, -0.09, -0.24 } -- (a folded station: 21 by 21 by 31 km)

local bays = {}
for _, z in ipairs(BAY_Z) do -- filled from the bow back, upper racks first
  for _, c in ipairs({ { -BAY_X, BAY_Y }, { BAY_X, BAY_Y }, { -BAY_X, -BAY_Y }, { BAY_X, -BAY_Y } }) do bays[#bays + 1] = { c[1], c[2], z } end
end

local hull = {
  -- the keel: a spine and the cross of plates between the racks
  { "lathe", at = { 0, 0, 0 }, stations = { { -0.46, 0.012 }, { -0.42, 0.02 }, { 0.42, 0.02 }, { 0.45, 0.012 } }, sides = 12, color = HULL },
  { "box", at = { 0, 0, 0.06 }, size = { 0.003, 0.2, 0.76 }, color = PANEL },
  { "box", at = { 0, 0, 0.06 }, size = { 0.2, 0.0008, 0.761 }, color = PANEL }, -- (a little longer: its ends not in the upright plate's)
  -- the cradle frames between the bays, with a lit band each
  { "torus", at = { 0, 0, -0.315 }, axis = "z", r = 0.125, tube = 0.005, sides = 8, segments = 40, color = HULL, array = { 6, { 0, 0, 0.15 } } },
  { "torus", at = { 0, 0, -0.315 }, axis = "z", r = 0.13, tube = 0.0015, segments = 40, color = ENGINE, glow = true, array = { 6, { 0, 0, 0.15 } } },
  -- the frames' window bands: two rows on each face of every ring (the ring galleries' windows)
  { "torus", at = { 0, 0, -0.3197 }, axis = "z", r = 0.1235, tube = 0.0006, sides = 6, segments = 64, color = WINDOW, glow = true, array = { 6, { 0, 0, 0.15 } } },
  { "torus", at = { 0, 0, -0.3197 }, axis = "z", r = 0.1265, tube = 0.0006, sides = 6, segments = 64, color = WINDOW, glow = true, array = { 6, { 0, 0, 0.15 } } },
  { "torus", at = { 0, 0, -0.3103 }, axis = "z", r = 0.1235, tube = 0.0006, sides = 6, segments = 64, color = WINDOW, glow = true, array = { 6, { 0, 0, 0.15 } } },
  { "torus", at = { 0, 0, -0.3103 }, axis = "z", r = 0.1265, tube = 0.0006, sides = 6, segments = 64, color = WINDOW, glow = true, array = { 6, { 0, 0, 0.15 } } },
  -- the spine's windows: four lit strips along it, between the keel plates (the decks inside look out through them)
  { "box", at = { 0.0141, 0.0141, 0.05 }, size = { 0.0012, 0.0012, 0.72 }, color = WINDOW, glow = true, mirror = true },
  { "box", at = { 0.0141, -0.0141, 0.05 }, size = { 0.0012, 0.0012, 0.72 }, color = WINDOW, glow = true, mirror = true },
  { "strut", from = { 0, 0.125, -0.315 }, to = { 0, 0.125, 0.435 }, size = { 0.008, 0.006 }, color = PANEL },
  { "strut", from = { 0, -0.125, -0.315 }, to = { 0, -0.125, 0.435 }, size = { 0.008, 0.006 }, color = PANEL },
  { "strut", from = { 0.125, 0, -0.315 }, to = { 0.125, 0, 0.435 }, size = { 0.006, 0.008 }, color = PANEL, mirror = true },
  -- the bow: the Drop Ship's hangar, its doors ahead, and the bridge tower on top (it ends behind the seat)
  { "taper", at = { 0, -0.005, 0.47 }, size = { 0.16, 0.08, 0.08 }, top = { 0.12, 0.06 }, shift = { 0, 0 }, color = HULL },
  { "box", at = { 0, -0.005, 0.511 }, size = { 0.07, 0.05, 0.002 }, color = DARK },
  { "box", at = { 0, -0.005, 0.51245 }, size = { 0.002, 0.048, 0.001 }, color = WINDOW, glow = true }, -- (not in the doors' face)
  { "taper", at = { 0, 0.0875, 0.47 }, size = { 0.06, 0.105, 0.06 }, top = { 0.04, 0.045 }, shift = { 0, -0.005 }, color = HULL },
  { "box", at = { 0, 0.07, 0.497 }, size = { 0.03, 0.006, 0.002 }, color = WINDOW, glow = true },
  -- (keep: the model leaves it to these parts) the Crown: a round hall 80 m across at the aft edge of the tower's top (30.8 km up, above the dorsal plates: the ship lies below it), under a glass dome, its
  -- observation balcony out over the tower's back face (crews spec)
  { "lathe", axis = "y", at = { 0, 0.14, 0.4425 }, stations = { { -0.00008, 0.00016 }, { -0.000001, 0.000186 } }, sides = 32, color = HULL, keep = true }, -- (just under the Crown's floor)
  { "lathe", axis = "y", at = { 0, 0.14, 0.4425 }, stations = { { 0, 0.00018 }, { 0.000032, 0.00017 }, { 0.000053, 0.000133 }, { 0.000069, 0.00008 }, { 0.000075, 0.000027 } },
    sides = 32, color = WINDOW, glow = true, keep = true },
  { "box", at = { 0.07, -0.005, 0.47 }, size = { 0.004, 0.004, 0.07 }, color = WINDOW, glow = true, mirror = true, array = { 3, { 0, -0.015, 0 } } },
  -- the stern: the jump ring on four struts, radiator wings, the engine block and its nozzles
  { "torus", at = { 0, 0, -0.37 }, axis = "z", r = 0.16, tube = 0.01, sides = 8, segments = 48, color = DARK },
  { "torus", at = { 0, 0, -0.37 }, axis = "z", r = 0.16, tube = 0.006, sides = 8, segments = 48, color = RING, glow = true, array = { 2, { 0, 0, 0.02 } } },
  { "strut", from = { 0.02, 0.02, -0.37 }, to = { 0.11, 0.11, -0.37 }, size = { 0.012, 0.012 }, color = PANEL, mirror = true },
  { "strut", from = { 0.02, -0.02, -0.37 }, to = { 0.11, -0.11, -0.37 }, size = { 0.012, 0.012 }, color = PANEL, mirror = true },
  { "taper", at = { 0.2, 0, -0.4 }, size = { 0.16, 0.004, 0.1 }, top = { 0.14, 0.07 }, shift = { 0.01, -0.01 }, color = DARK, mirror = true },
  { "box", at = { 0.2, 0.003, -0.4 }, size = { 0.12, 0.0015, 0.003 }, color = RING, glow = true, mirror = true, array = { 3, { 0, 0, -0.025 } } },
  { "taper", at = { 0, 0, -0.43 }, size = { 0.12, 0.12, 0.06 }, top = { 0.1, 0.1 }, color = PANEL },
  { "lathe", at = { 0.035, 0.035, -0.47 }, stations = { { -0.02, 0.022 }, { 0.02, 0.028 } }, sides = 12, color = DARK, mirror = true, array = { 2, { 0, -0.07, 0 } } },
  { "lathe", at = { 0.035, 0.035, -0.491 }, stations = { { 0, 0.02 }, { 0.002, 0.017 } }, sides = 12, color = ENGINE, glow = true, mirror = true, array = { 2, { 0, -0.07, 0 } } },
  -- sensor spires and beacons
  { "strut", from = { 0.012, 0.139, 0.47 }, to = { 0.012, 0.17, 0.47 }, size = { 0.003, 0.003 }, color = DARK }, -- (ahead of the Crown)
  { "ball", at = { 0.012, 0.17, 0.47 }, r = 0.004, color = BEACON, glow = true },
  { "ball", at = { 0, -0.131, -0.315 }, r = 0.004, color = BEACON, glow = true },
}

return {
  id = "jump_ship", model = "models/jump_ship.glb", name = "Jump Ship", size_m = 220000, place = "orbit", offset = { 0, 3.0e7, 0 },
  -- docked in a hangar (interior.lua): how far its origin stands over the floor, where its boarding lift goes up (z from its
  -- centre), how high its hull starts there and its door is (m over the floor)
  dock = { rise = 37600, z = 95790, under = 8200, gate = 37670 },
  carries = { space_station = 20, drop_ship = 1 }, seat = { 0, 0.14 + (0.3 + 2.7) / 220000, 0.4425 }, -- (in the Crown: the seat point, cockpit.FLOOR over its floor)
  seat_within = true, -- (seated, its hull is drawn from within: chain.draw) roughness = 0.45, metalness = 0.55,
  bays = { space_station = { size = { 0.1, 0.1, 0.146 }, turn = "y_to_z", at = bays, shown = true }, -- (shown: the racks are open)
    drop_ship = { size = { 0.07, 0.05, 0.06 }, at = { { 0, -0.005, 0.47 } } } },
  sensors = { range = 1.5e13, resolution = 1e6, kinds = { "thermal", "EM", "exotic" } }, -- (sensor-system spec: how far, how small, which signatures)
  cockpit = { width = 28, height = 8, depth = 18, posts = 6, screens = 8, color = { 0.82, 0.84, 0.87 }, open = true, -- (in the Crown)
    instruments = require("dolls.cockpits.jump_ship") },
  controller = { kind = "orbit" },
  interior = "dolls.jump_ship_interior", -- (hull-true: the Keel Line, jump-ship-interior spec)
  style = { livery = 0.66 }, -- (interior/style.lua: the Makers' shell with people's fittings)
  hull = hull,
}

-- The Space Station (31 km): deployed into orbit over one planet, its base. A spindle through a hangar drum that holds
-- one Drop Ship (doll-nesting spec: 13.3 by 8.8 by 9.6 km; the drum is 18 km across and 10.5 km high), twin
-- habitat rings on spokes, solar arrays, the command arm with the bridge. The rings, their windows and spokes fold in
-- round the drum for the jump (fold = true: dolls/hull.lua builds them apart); the Jump Ship carries twenty folded.
local HULL, PANEL, DARK, SOLAR = { 0.9, 0.91, 0.93 }, { 0.72, 0.75, 0.8 }, { 0.4, 0.42, 0.47 }, { 0.12, 0.16, 0.34 }
local GLOW, WINDOW, BEACON = { 0.4, 0.85, 1 }, { 1, 0.94, 0.82 }, { 1, 0.3, 0.15 }
return {
  id = "space_station", model = "models/space_station.glb", far_model = "models/space_station_far.glb", name = "Space Station", size_m = 31000, place = "orbit", offset = { 0, 4.0e5, 0 },
  carries = { drop_ship = 1 }, -- (the Drop Ship holds a Continental Explorer: the station sends them down in one)
  seat = { 0, 0.2, 0.37 }, roughness = 0.4, metalness = 0.65,
  folded = 0.75, -- how far the folding parts come in for the jump (their size across, folded / open)
  bays = { drop_ship = { size = { 0.44, 0.3, 0.32 }, at = { { 0, 0, 0 } } } }, -- (in the drum: dolls/jump_ship.lua says how bays read)
  sensors = { range = 1e7, resolution = 1e4, kinds = { "thermal", "EM", "seismic" } }, -- (sensor-system spec: how far, how small, which signatures)
  cockpit = { width = 18, height = 6, depth = 14, posts = 4, screens = 6, color = { 0.82, 0.84, 0.87 },
    instruments = require("dolls.cockpits.space_station") },
  controller = { kind = "orbit" },
  style = { livery = 0.5 }, -- (interior/style.lua: the Makers' shell with people's fittings)
  hull = {
    -- the spindle, above and below the drum, and the docking spires at both ends
    { "lathe", axis = "y", at = { 0, 0, 0 }, stations = { { 0.18, 0.06 }, { 0.3, 0.05 }, { 0.42, 0.03 }, { 0.5, 0.01 } }, sides = 16, color = HULL },
    { "lathe", axis = "y", at = { 0, 0, 0 }, stations = { { -0.5, 0.01 }, { -0.42, 0.03 }, { -0.3, 0.05 }, { -0.18, 0.06 } }, sides = 16, color = HULL },
    -- the hangar drum: the Drop Ship's bay, its doors underneath and a lit band round it
    { "lathe", axis = "y", at = { 0, 0, 0 }, stations = { { -0.19, 0.22 }, { -0.17, 0.29 }, { 0.17, 0.29 }, { 0.19, 0.22 } }, sides = 24, cap = true, color = HULL },
    { "torus", at = { 0, 0.17, 0 }, axis = "y", r = 0.285, tube = 0.008, segments = 40, color = PANEL, array = { 2, { 0, -0.34, 0 } } },
    { "torus", at = { 0, 0, 0 }, axis = "y", r = 0.292, tube = 0.004, segments = 48, color = WINDOW, glow = true },
    { "greebles", at = { 0, 0, 0.288 }, size = { 0.2, 0.28 }, count = 30, height = 0.006, seed = 21, face = "front", color = PANEL },
    { "box", at = { 0, -0.191, 0 }, size = { 0.3, 0.004, 0.2 }, color = DARK }, -- (the bay doors)
    { "box", at = { 0, -0.194, 0 }, size = { 0.004, 0.002, 0.2 }, color = GLOW, glow = true },
    -- the habitat rings, their lit window belts and the spokes (they fold in round the drum for the jump)
    { "torus", at = { 0, 0.06, 0 }, axis = "y", r = 0.42, tube = 0.03, sides = 10, segments = 48, color = HULL, fold = true },
    { "torus", at = { 0, -0.06, 0 }, axis = "y", r = 0.42, tube = 0.03, sides = 10, segments = 48, color = HULL, fold = true },
    { "torus", at = { 0, 0.06, 0 }, axis = "y", r = 0.452, tube = 0.004, segments = 64, color = WINDOW, glow = true, fold = true },
    { "torus", at = { 0, -0.06, 0 }, axis = "y", r = 0.452, tube = 0.004, segments = 64, color = WINDOW, glow = true, fold = true },
    { "strut", from = { 0.29, 0.06, 0 }, to = { 0.4, 0.06, 0 }, size = { 0.02, 0.02 }, color = DARK, mirror = true, array = { 2, { 0, -0.12, 0 } }, fold = true },
    { "strut", from = { 0, 0.06, 0.29 }, to = { 0, 0.06, 0.4 }, size = { 0.02, 0.02 }, color = DARK, array = { 2, { 0, -0.12, 0 } }, fold = true },
    { "strut", from = { 0, 0.06, -0.29 }, to = { 0, 0.06, -0.4 }, size = { 0.02, 0.02 }, color = DARK, array = { 2, { 0, -0.12, 0 } }, fold = true },
    -- solar arrays on trusses above and below
    { "strut", from = { 0, 0.36, 0 }, to = { 0.3, 0.36, 0 }, size = { 0.012, 0.012 }, color = DARK, mirror = true },
    { "box", at = { 0.2, 0.36, 0.06 }, size = { 0.16, 0.003, 0.1 }, color = SOLAR, mirror = true, array = { 2, { 0, 0, -0.12 } } },
    { "strut", from = { 0, -0.36, 0 }, to = { 0, -0.36, 0.3 }, size = { 0.012, 0.012 }, color = DARK },
    { "box", at = { 0.06, -0.36, 0.2 }, size = { 0.1, 0.003, 0.16 }, color = SOLAR, mirror = true },
    -- the command arm on top of the drum and its bridge (the bridge ends behind the seat; it folds in too)
    { "strut", from = { 0, 0.2, 0.1 }, to = { 0, 0.2, 0.33 }, size = { 0.03, 0.025 }, color = PANEL, fold = true },
    { "taper", at = { 0, 0.2, 0.345 }, size = { 0.06, 0.04, 0.05 }, top = { 0.05, 0.04 }, color = HULL, fold = true },
    { "box", at = { 0, 0.207, 0.37 }, size = { 0.04, 0.01, 0.002 }, color = WINDOW, glow = true, fold = true },
    -- beacons at the spires
    { "ball", at = { 0, 0.5, 0 }, r = 0.008, color = BEACON, glow = true },
    { "ball", at = { 0, -0.5, 0 }, r = 0.008, color = GLOW, glow = true },
  },
}

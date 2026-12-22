-- Harbour (2,880 km): the moon-sized station where the Jump Ships berth, and the eighth doll, though nobody has
-- noticed (CONCEPT 2.1 and 3.2). It stays in orbit of the home world, holds the Commander's Jump Ship docked, and is
-- walked like every doll. It has no cockpit: its bridge is not there to find (yet). A sphere of decks in a cage of
-- rings, with the berths as long slots round its waist.
local HULL, PANEL, DARK = { 0.88, 0.89, 0.9 }, { 0.68, 0.7, 0.74 }, { 0.36, 0.38, 0.42 }
local WINDOW, BEACON = { 1, 0.94, 0.82 }, { 1, 0.3, 0.15 }
return {
  id = "harbour", model = "models/harbour.glb", name = "Harbour", size_m = 2880000, place = "orbit", offset = { 0, 3.6e7, 0 },
  carries = { jump_ship = 1 }, seat = { 0, 0, 0 }, roughness = 0.55, metalness = 0.5,
  sensors = { range = 1, resolution = 1e12, kinds = {} }, -- (it sees nothing: its eyes are shut)
  controller = { kind = "fixed" },
  style = { livery = 0.12 }, -- (interior/style.lua: the Makers' shell with people's fittings)
  concourse = { width = 36, depth = 30, height = 9 }, -- the hall at the front of its main deck (interior.lua)
  hull = {
    { "lathe", axis = "y", at = { 0, 0, 0 }, stations = { { -0.42, 0.12 }, { -0.36, 0.26 }, { -0.2, 0.4 }, { 0, 0.45 }, { 0.2, 0.4 }, { 0.36, 0.26 }, { 0.42, 0.12 } }, sides = 24, cap = true, color = HULL },
    { "torus", at = { 0, 0, 0 }, axis = "y", r = 0.47, tube = 0.02, sides = 8, segments = 48, color = PANEL },
    { "torus", at = { 0, 0.2, 0 }, axis = "y", r = 0.42, tube = 0.012, sides = 8, segments = 48, color = PANEL, array = { 2, { 0, -0.4, 0 } } },
    { "torus", at = { 0, 0, 0 }, axis = "x", r = 0.49, tube = 0.012, sides = 8, segments = 48, color = DARK },
    { "torus", at = { 0, 0, 0 }, axis = "z", r = 0.49, tube = 0.012, sides = 8, segments = 48, color = DARK },
    { "torus", at = { 0, 0.06, 0 }, axis = "y", r = 0.455, tube = 0.004, segments = 64, color = WINDOW, glow = true, array = { 3, { 0, -0.06, 0 } } },
    { "box", at = { 0.46, 0, 0 }, size = { 0.03, 0.05, 0.2 }, color = DARK, mirror = true }, -- the berths' slots
    { "box", at = { 0.476, 0, 0 }, size = { 0.004, 0.03, 0.18 }, color = WINDOW, glow = true, mirror = true },
    { "ball", at = { 0, 0.45, 0 }, r = 0.012, color = BEACON, glow = true },
    { "ball", at = { 0, -0.45, 0 }, r = 0.012, color = BEACON, glow = true },
  },
}

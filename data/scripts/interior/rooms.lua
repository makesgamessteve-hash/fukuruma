-- The rooms of the dolls (vessel-interiors spec): what a room of each type is for and what stands in it. A room's
-- furniture is a list of hull parts (dolls/hull.lua) in metres, in the room's own frame: x across the room (0 at its
-- centre, +x away from the corridor; the door is at x = -w/2, z = 0), y up from the floor, z along the corridor.
-- Furniture keeps the doorway and a walkway along the room's middle clear. fixture: what the Commander's hand does
-- there ({kind, x, z} in the same frame). lights(w, d): the room's lamps {x, y, z, color, intensity, radius, shadow}
-- in the same frame, the first the key light (shadow: it may cast shadows). Mods add room types with rooms.register.
local rooms = { types = {} }

local STEEL, DARK, WHITE, WOOD = { 0.7, 0.72, 0.75 }, { 0.42, 0.44, 0.48 }, { 0.9, 0.91, 0.92 }, { 0.74, 0.72, 0.68 } -- (visual-style: pale; WOOD a light composite)
local FABRIC, GREEN, LEAF, SOIL = { 0.44, 0.54, 0.68 }, { 0.25, 0.5, 0.22 }, { 0.3, 0.62, 0.26 }, { 0.3, 0.22, 0.15 }
local LAMP, SCREEN, WARN, GROW = { 0.95, 0.97, 1 }, { 0.3, 0.75, 1 }, { 1, 0.5, 0.15 }, { 1, 0.75, 0.9 }

function rooms.register(name, def) rooms.types[name] = def end

local function chair(x, z, facing)
  return { "box", at = { x, 0.45, z }, size = { 0.5, 0.08, 0.5 }, color = FABRIC },
    { "box", at = { x - facing * 0.22, 0.75, z }, size = { 0.06, 0.6, 0.5 }, color = FABRIC },
    { "box", at = { x, 0.22, z }, size = { 0.08, 0.44, 0.08 }, color = DARK }
end

local function add(list, ...)
  for _, p in ipairs({ ... }) do list[#list + 1] = p end
  return list
end

rooms.register("galley", { lights = function(w, d) return { -- warm over the table, the counter's strip, the hob's glow
  { 0.3, 2.9, 0, { 1, 0.78, 0.5 }, 7, 9, true }, { w / 2 - 0.6, 2.4, 0, { 1, 0.9, 0.75 }, 2.5, 5 },
  { w / 2 - 0.45, 1.2, -d / 4, { 1, 0.45, 0.12 }, 0.6, 2 } } end, fixture = "eat", parts = function(w, d)
  local p = {
    { "box", at = { w / 2 - 0.45, 0.45, 0 }, size = { 0.9, 0.9, d - 1.2 }, color = STEEL }, -- counters along the far wall
    { "box", at = { w / 2 - 0.45, 0.92, 0 }, size = { 0.94, 0.05, d - 1.1 }, color = WHITE },
    { "box", at = { w / 2 - 0.3, 1.9, 0 }, size = { 0.6, 0.7, d - 1.2 }, color = STEEL }, -- cupboards
    { "box", at = { w / 2 - 0.45, 0.955, -d / 4 }, size = { 0.5, 0.02, 0.6 }, color = WARN, glow = true }, -- the hob
    { "box", at = { w / 2 - 0.4, 1.0, d / 2 - 0.9 }, size = { 0.8, 2.0, 0.9 }, color = WHITE }, -- the fridge
    { "box", at = { 0.3, 0.74, 0 }, size = { 1.2, 0.06, 2.6 }, color = WOOD }, -- the table
    { "box", at = { 0.3, 0.37, 0 }, size = { 0.12, 0.74, 2.2 }, color = DARK },
  }
  for _, z in ipairs({ -0.8, 0.8 }) do add(p, chair(-0.6, z, 1)) add(p, chair(1.2, z, -1)) end -- (facing the table)
  add(p, { "box", at = { 0.3, 3.0, 0 }, size = { 0.4, 0.06, 1.6 }, color = LAMP, glow = true })
  return p
end, spots = function(w, d) -- (crews spec: at the table)
  return { { -0.6, -0.8, math.pi / 2, "sit" }, { -0.6, 0.8, math.pi / 2, "sit" }, { 1.2, -0.8, -math.pi / 2, "sit" },
    { 1.2, 0.8, -math.pi / 2, "sit" }, { w / 2 - 1.3, -d / 4, math.pi / 2, "stand" } }
end })

rooms.register("quarters", { lights = function(w, d) return { -- a dim ceiling lamp, reading lights at the bunks and the desk's screen
  { 0, 3.0, 0, { 1, 0.8, 0.6 }, 3, 8, true }, { w / 2 - 0.3, 1.6, -d / 4 + 0.3, { 1, 0.75, 0.45 }, 1.2, 3 },
  { w / 2 - 0.3, 1.6, d / 4 + 0.3, { 1, 0.75, 0.45 }, 1.2, 3 }, { 0.2, 1.3, -d / 2 + 0.4, { 0.4, 0.7, 1 }, 0.8, 3 } } end, fixture = "sleep", parts = function(w, d)
  local p = {}
  for _, z in ipairs({ -d / 4, d / 4 }) do
    add(p, { "box", at = { w / 2 - 1.1, 0.25, z }, size = { 2.1, 0.5, 1.0 }, color = DARK }, -- a bunk
      { "box", at = { w / 2 - 1.1, 0.56, z }, size = { 2.0, 0.14, 0.95 }, color = FABRIC },
      { "box", at = { w / 2 - 0.25, 0.7, z }, size = { 0.4, 0.14, 0.7 }, color = WHITE },
      { "box", at = { w / 2 - 0.06, 1.0, z }, size = { 0.12, 2.0, 1.1 }, color = STEEL },
      { "box", at = { w / 2 - 0.12, 1.6, z + 0.3 }, size = { 0.04, 0.12, 0.2 }, color = LAMP, glow = true })
  end
  add(p, { "box", at = { -w / 2 + 0.35, 1.0, d / 2 - 0.8 }, size = { 0.6, 2.0, 1.2 }, color = STEEL }, -- lockers
    { "box", at = { 0.2, 0.75, -d / 2 + 0.4 }, size = { 1.4, 0.05, 0.6 }, color = WOOD }, -- a desk and its chair
    { "box", at = { 0.2, 0.37, -d / 2 + 0.4 }, size = { 1.3, 0.74, 0.04 }, color = DARK },
    { "box", at = { 0.2, 1.3, -d / 2 + 0.08 }, size = { 0.7, 0.45, 0.04 }, color = SCREEN, glow = true })
  add(p, chair(0.2, -d / 2 + 1.0, -1))
  return p
end, spots = function(w, d) -- (crews spec: on a bunk, at the desk)
  return { { w / 2 - 1.3, -d / 4, -math.pi / 2, "sit", seat = 0.63 }, { w / 2 - 1.3, d / 4, -math.pi / 2, "sit", seat = 0.63 },
    { 0.2, -d / 2 + 1.0, math.pi, "sit" } }
end })

rooms.register("bath", { lights = function(w, d) return { -- bright and cool, the mirror's strip
  { 0, 3.0, 0, { 0.9, 0.95, 1 }, 6, 9, true }, { 0.4, 2.0, d / 2 - 0.4, { 1, 0.95, 0.85 }, 2.5, 4 } } end, parts = function(w, d)
  local p = {}
  for i = 0, 2 do -- shower stalls along the far wall, glass fronts
    local z = -d / 2 + 1.2 + i * 1.4
    add(p, { "box", at = { w / 2 - 0.6, 1.1, z + 0.65 }, size = { 1.2, 2.2, 0.06 }, color = WHITE },
      { "box", at = { w / 2 - 1.2, 1.1, z }, size = { 0.04, 2.0, 1.2 }, color = { 0.5, 0.65, 0.7 } },
      { "box", at = { w / 2 - 0.1, 2.2, z }, size = { 0.2, 0.06, 0.3 }, color = STEEL })
  end
  add(p, { "box", at = { 0.4, 0.45, d / 2 - 0.35 }, size = { 3.0, 0.9, 0.6 }, color = WHITE }, -- the basins
    { "box", at = { 0.4, 1.6, d / 2 - 0.05 }, size = { 2.8, 0.9, 0.04 }, color = { 0.7, 0.8, 0.85 } }, -- the mirror
    { "box", at = { 0.4, 2.15, d / 2 - 0.1 }, size = { 2.8, 0.06, 0.06 }, color = LAMP, glow = true },
    { "box", at = { -w / 2 + 0.6, 1.1, -d / 2 + 0.8 }, size = { 1.2, 2.2, 0.06 }, color = STEEL }, -- the toilet cubicle
    { "box", at = { -w / 2 + 1.2, 1.1, -d / 2 + 0.4 }, size = { 0.06, 2.2, 0.8 }, color = STEEL },
    { "box", at = { -w / 2 + 0.4, 0.22, -d / 2 + 0.4 }, size = { 0.4, 0.44, 0.55 }, color = WHITE })
  return p
end })

rooms.register("med bay", { lights = function(w, d) return { -- clinical over the beds, the monitors' glow
  { w / 2 - 1.3, 2.9, -d / 4, { 0.85, 1, 0.95 }, 5, 7, true }, { w / 2 - 1.3, 2.9, d / 4, { 0.85, 1, 0.95 }, 5, 7, true },
  { w / 2 - 0.4, 1.5, 0, { 0.3, 0.75, 1 }, 1.2, 4 } } end, fixture = "heal", parts = function(w, d)
  local p = {}
  for _, z in ipairs({ -d / 4, d / 4 }) do
    add(p, { "box", at = { w / 2 - 1.3, 0.45, z }, size = { 2.0, 0.12, 0.85 }, color = WHITE }, -- a med bed under its scanner arch
      { "box", at = { w / 2 - 1.3, 0.22, z }, size = { 1.6, 0.44, 0.5 }, color = STEEL },
      { "torus", at = { w / 2 - 1.3, 0.5, z }, axis = "x", r = 0.75, tube = 0.06, sides = 6, segments = 16, color = STEEL },
      { "box", at = { w / 2 - 0.15, 1.5, z }, size = { 0.06, 0.6, 0.8 }, color = SCREEN, glow = true })
  end
  add(p, { "box", at = { -w / 2 + 0.35, 1.0, d / 2 - 1.0 }, size = { 0.6, 2.0, 1.6 }, color = WHITE }, -- the cabinets
    { "box", at = { -w / 2 + 0.66, 1.4, d / 2 - 1.0 }, size = { 0.02, 0.2, 0.2 }, color = { 1, 0.2, 0.2 }, glow = true })
  return p
end })

rooms.register("engine room", { lights = function(w, d) return { -- the reactor's rings, a work lamp, the console's amber
  { -w / 2 + 1.4, 2.8, 0, { 1, 0.72, 0.42 }, 5, 9, true }, { w / 4, 1.9, 0, { 0.35, 0.8, 1 }, 4, 7, true },
  { -w / 2 + 1.4, 1.3, -d / 2 + 0.7, { 1, 0.5, 0.15 }, 0.8, 3 } } end, fixture = "maintain", parts = function(w, d)
  return {
    { "lathe", axis = "y", at = { w / 4, 0, 0 }, stations = { { 0, 1.4 }, { 0.4, 1.5 }, { 2.6, 1.5 }, { 3.0, 1.2 } }, sides = 16, color = STEEL },
    { "torus", at = { w / 4, 1.5, 0 }, axis = "y", r = 1.52, tube = 0.08, sides = 6, segments = 24, color = SCREEN, glow = true },
    { "torus", at = { w / 4, 2.2, 0 }, axis = "y", r = 1.52, tube = 0.08, sides = 6, segments = 24, color = SCREEN, glow = true },
    { "strut", from = { w / 4, 2.6, 0 }, to = { w / 2 - 0.2, 2.6, -d / 2 + 0.4 }, size = { 0.3, 0.3 }, color = DARK },
    { "strut", from = { w / 4, 2.6, 0 }, to = { w / 2 - 0.2, 2.6, d / 2 - 0.4 }, size = { 0.3, 0.3 }, color = DARK },
    { "strut", from = { w / 2 - 0.3, 0.3, -d / 2 + 0.4 }, to = { w / 2 - 0.3, 3.0, -d / 2 + 0.4 }, size = { 0.25, 0.25 }, color = DARK },
    { "box", at = { -w / 2 + 1.4, 0.55, -d / 2 + 0.5 }, size = { 1.6, 1.1, 0.6 }, color = DARK }, -- the maintenance console
    { "box", at = { -w / 2 + 1.4, 1.15, -d / 2 + 0.35 }, size = { 1.4, 0.4, 0.05 }, color = WARN, glow = true },
    { "box", at = { 0.0, 0.05, 0 }, size = { 0.9, 0.1, d - 1.0 }, color = { 0.8, 0.65, 0.1 } }, -- the hazard stripe
  }
end })

rooms.register("life support", { lights = function(w, d) return {
  { 0, 3.0, 0, { 0.8, 1, 0.9 }, 5, 9, true }, { w / 2 - 1.2, 1.3, 0, { 0.3, 0.75, 1 }, 1, 4 } } end, parts = function(w, d)
  local p = {}
  for i = -1, 1 do
    add(p, { "lathe", axis = "y", at = { w / 2 - 1.0, 0, i * 2.4 }, stations = { { 0, 0.8 }, { 2.4, 0.8 }, { 2.8, 0.4 } }, sides = 12, color = WHITE },
      { "box", at = { w / 2 - 1.0, 1.2, i * 2.4 + 0.82 }, size = { 0.3, 0.2, 0.02 }, color = SCREEN, glow = true })
  end
  add(p, { "torus", at = { -w / 2 + 1.4, 1.6, d / 2 - 0.2 }, axis = "z", r = 0.8, tube = 0.1, sides = 6, segments = 16, color = STEEL },
    { "strut", from = { -w / 2 + 1.4, 1.6, d / 2 - 0.2 }, to = { w / 2 - 1.0, 2.8, 0 }, size = { 0.2, 0.2 }, color = DARK })
  return p
end })

rooms.register("workshop", { lights = function(w, d) return { -- a hard lamp over the bench
  { w / 2 - 0.8, 2.8, 0, { 1, 0.9, 0.75 }, 7, 8, true }, { -w / 2 + 1, 2.9, 0, { 1, 0.85, 0.65 }, 2.5, 6 } } end, fixture = "workbench", parts = function(w, d)
  local p = {
    { "box", at = { w / 2 - 0.5, 0.45, 0 }, size = { 1.0, 0.9, d - 2 }, color = STEEL }, -- the workbench
    { "box", at = { w / 2 - 0.5, 0.93, 0 }, size = { 1.05, 0.06, d - 1.9 }, color = WOOD },
    { "box", at = { w / 2 - 0.05, 1.8, 0 }, size = { 0.1, 1.2, d - 2 }, color = DARK }, -- the tool wall
    { "ball", at = { w / 2 - 0.6, 1.0, -1.5 }, r = 0.15, color = WARN }, -- a robot arm
    { "strut", from = { w / 2 - 0.6, 1.0, -1.5 }, to = { w / 2 - 0.9, 1.8, -1.0 }, size = { 0.1, 0.1 }, color = WARN },
    { "strut", from = { w / 2 - 0.9, 1.8, -1.0 }, to = { w / 2 - 0.7, 1.4, -0.4 }, size = { 0.08, 0.08 }, color = WARN },
  }
  for i = 0, 2 do add(p, { "box", at = { -w / 2 + 0.7, 0.4 + i * 0.8, d / 2 - 0.9 }, size = { 1.2, 0.8, 1.2 }, color = WOOD }) end
  return p
end })

rooms.register("lab", { lights = function(w, d) return {
  { 0, 3.0, 0, { 0.92, 0.97, 1 }, 6, 9, true }, { w / 2 - 0.5, 1.3, 0, { 0.3, 0.75, 1 }, 1.5, 4 } } end, fixture = "lab", parts = function(w, d)
  local p = {
    { "box", at = { w / 2 - 0.5, 0.45, 0 }, size = { 1.0, 0.9, d - 2 }, color = WHITE },
    { "box", at = { w / 2 - 0.05, 1.5, 0 }, size = { 0.06, 0.8, 2.0 }, color = SCREEN, glow = true },
    { "lathe", axis = "y", at = { -w / 2 + 1.0, 0, d / 2 - 1.0 }, stations = { { 0, 0.5 }, { 1.0, 0.5 }, { 1.2, 0.3 } }, sides = 12, color = STEEL }, -- a centrifuge
  }
  for i = -2, 2 do
    add(p, { "lathe", axis = "y", at = { w / 2 - 0.5, 0.92, i * 0.6 }, stations = { { 0, 0.08 }, { 0.3, 0.08 } }, sides = 8,
      color = i % 2 == 0 and GREEN or SCREEN, glow = true }) -- sample jars
  end
  return p
end })

rooms.register("suit bay", { lights = function(w, d) return {
  { -0.5, 4.0, 0, { 1, 0.9, 0.75 }, 6, 10, true }, { w / 2 - 1.6, 4.1, 0, { 0.85, 0.92, 1 }, 4, 6 },
  { w / 2 - 0.4, 0.5, 0, { 1, 0.5, 0.15 }, 1.2, 4 } } end, fixture = "suit", parts = function(w, d)
  local x = w / 2 - 0.9 -- (the suit stands here, its back to the far wall: main.lua draws it while the doll holds it)
  local p = {
    { "lathe", axis = "y", at = { x, 0, 0 }, stations = { { 0, 1.5 }, { 0.12, 1.5 }, { 0.12, 1.3 }, { 0.2, 1.3 } }, sides = 20, cap = true, color = DARK }, -- the turntable
    { "torus", at = { x, 0.205, 0 }, axis = "y", r = 1.36, tube = 0.03, sides = 4, segments = 32, color = WARN, glow = true },
    { "box", at = { w / 2 - 0.15, 2.2, 0 }, size = { 0.3, 4.4, 2.8 }, color = { 0.62, 0.64, 0.68 } }, -- the back frame
    { "strut", from = { w / 2 - 0.3, 0.2, -1.3 }, to = { w / 2 - 0.3, 4.4, -1.3 }, size = { 0.22, 0.22 }, color = STEEL },
    { "strut", from = { w / 2 - 0.3, 0.2, 1.3 }, to = { w / 2 - 0.3, 4.4, 1.3 }, size = { 0.22, 0.22 }, color = STEEL },
    { "box", at = { w / 2 - 0.7, 2.6, -1.15 }, size = { 0.9, 0.14, 0.14 }, color = STEEL }, -- the arms that hold it at the shoulders
    { "box", at = { w / 2 - 0.7, 2.6, 1.15 }, size = { 0.9, 0.14, 0.14 }, color = STEEL },
    { "box", at = { x, 4.45, 0 }, size = { 2.2, 0.25, 3.0 }, color = STEEL }, -- the charging gantry overhead
    { "box", at = { x, 4.31, 0 }, size = { 1.2, 0.04, 2.0 }, color = { 0.3, 0.34, 0.4 }, glow = true }, -- (dim: no glare from the door)
    { "strut", from = { x - 0.4, 4.3, -0.5 }, to = { w / 2 - 0.5, 2.3, -0.35 }, size = { 0.06, 0.06 }, color = { 0.32, 0.34, 0.38 } }, -- its cables
    { "strut", from = { x - 0.4, 4.3, 0.5 }, to = { w / 2 - 0.5, 2.3, 0.35 }, size = { 0.06, 0.06 }, color = { 0.32, 0.34, 0.38 } },
    { "box", at = { w / 2 - 0.32, 3.2, 0 }, size = { 0.05, 0.12, 1.4 }, color = WARN, glow = true },
  }
  for i = -3, 3 do -- hazard chevrons round the turntable's front
    p[#p + 1] = { "box", at = { x - 1.75, 0.012, i * 0.45 }, size = { 0.12, 0.02, 0.3 }, color = { 0.9, 0.7, 0.1 } }
  end
  return p
end })

rooms.register("clone bay", { lights = function(w, d) return {
  { 0, 3.0, 0, { 0.75, 0.95, 0.9 }, 5, 9, true }, { -w / 2 + 1, 3.0, 0, { 0.9, 0.95, 1 }, 4, 9 } } end, fixture = "clone", parts = function(w, d) -- (the lamp hangs over the room, not inside a tank)
  local p = {}
  for i = -1, 1 do
    add(p, { "lathe", axis = "y", at = { w / 2 - 1.0, 0, i * 2.4 }, stations = { { 0, 0.7 }, { 0.3, 0.7 }, { 0.3, 0.55 }, { 2.5, 0.55 }, { 2.5, 0.7 }, { 2.8, 0.7 } }, sides = 14, color = STEEL },
      { "lathe", axis = "y", at = { w / 2 - 1.0, 0.3, i * 2.4 }, stations = { { 0, 0.5 }, { 2.2, 0.5 } }, sides = 14, color = { 0.3, 0.9, 0.7 }, glow = true })
  end
  return p
end })

rooms.register("drone bay", { lights = function(w, d) return { { 0, 3.0, 0, { 0.85, 0.9, 1 }, 5, 9, true } } end, parts = function(w, d)
  local p = {}
  for i = -1, 1 do add(p, { "box", at = { w / 2 - 0.4, 1.4, i * 2.2 }, size = { 0.8, 2.8, 1.6 }, color = DARK },
    { "box", at = { w / 2 - 0.82, 1.4 + (i % 2) * 0.4, i * 2.2 }, size = { 0.04, 0.1, 1.2 }, color = SCREEN, glow = true }) end
  return p
end })

rooms.register("cargo deck", { lights = function(w, d) return { -- an amber work light
  { 0, 3.0, 0, { 1, 0.78, 0.45 }, 5, 9, true } } end, parts = function(w, d)
  local p = {}
  for i = 0, 5 do
    local x, z, h = w / 2 - 0.8 - (i % 2) * 1.6, -d / 2 + 1.2 + (i // 2) * 2.2, 0.8 + (i % 3) * 0.4
    add(p, { "box", at = { x, h / 2, z }, size = { 1.4, h, 1.4 }, color = i % 2 == 0 and WOOD or STEEL })
  end
  return p
end })

-- The lift lobby: two lift cars in the far wall, up and down to the doll's other decks (interior.lua places their
-- fixtures), with their doors framed in light and arrows over them.
-- Harbour's hidden bridge (story/ending.lua): the Makers' hall behind the carving. A dais in its middle with the seat
-- that holds its Commander; eight rings round it, one inside the other, the Makers' carving made light.
rooms.register("makers bridge", { lights = function(w, d) return {
  { 0, 11, 0, { 0.8, 0.9, 1 }, 100, 32, true }, { 0, 3.2, -2.5, { 0.95, 0.95, 1 }, 24, 12 },
  { -w / 2 + 3, 9, 0, { 0.85, 0.92, 1 }, 45, 24 }, { w / 2 - 3, 9, 0, { 0.85, 0.92, 1 }, 45, 24 } } end, parts = function(w, d)
  local BRONZE, SHELL = { 0.8, 0.82, 0.85 }, { 0.62, 0.64, 0.68 } -- (the Makers' pale titanium and shell: interior/style.lua)
  local p = {
    { "lathe", axis = "y", at = { 0, 0, 0 }, stations = { { 0, 6 }, { 0.4, 6 }, { 0.4, 5.2 }, { 0.8, 5.2 }, { 0.8, 4 } }, sides = 24, cap = true, color = SHELL },
    { "taper", at = { 0, 1.6, 1.2 }, size = { 1.6, 1.6, 1.4 }, top = { 1, 1 }, color = BRONZE }, -- the seat
    { "taper", at = { 0, 3.2, 2.0 }, size = { 1.8, 3.2, 0.4 }, top = { 0.5, 1 }, color = BRONZE },
  }
  for i = 1, 8 do -- the eight rings, standing round the seat, the largest outermost
    p[#p + 1] = { "torus", at = { 0, 0.8 + i * 0.55, 3.2 }, axis = "z", r = 0.6 + i * 0.6, tube = 0.03 + i * 0.004, sides = 6, segments = 40,
      color = { 0.05 + i * 0.012, 0.16, 0.24 }, glow = true } -- (dim: eight of them bloom together)
  end
  for _, x in ipairs({ -w / 2 + 2, w / 2 - 2 }) do
    for z = -d / 2 + 4, d / 2 - 4, 6 do
      p[#p + 1] = { "lathe", axis = "y", at = { x, 0, z }, stations = { { 0, 1 }, { 0.5, 0.6 }, { 12.5, 0.6 }, { 13.2, 1.1 } }, sides = 10, color = BRONZE }
    end
  end
  return p
end })

-- Harbour's concourse (story-start spec): the hall where Commanders wait between contracts. The mission board stands
-- at its far wall behind a desk; benches, planters, stalls and the Makers' columns to the sides (the front stall on the
-- right is the yard's desk: yard.lua). The middle stays clear.
rooms.register("concourse", { lights = function(w, d) return {
  { 0, 7.5, d / 2 - 6, { 1, 0.9, 0.75 }, 60, 34, true }, { -w / 4, 7.5, -d / 6, { 1, 0.85, 0.7 }, 50, 32 },
  { w / 4, 7.5, -d / 6, { 1, 0.85, 0.7 }, 50, 32 }, { 0, 7.5, -d / 2 + 5, { 1, 0.9, 0.8 }, 40, 28 },
  { -12, 4, d / 2 - 4, { 0.6, 0.85, 1 }, 14, 12 } } end, parts = function(w, d) -- (the last: on the carving, story/ending.lua)
  local p = {
    { "box", at = { 0, 2.7, d / 2 - 0.25 }, size = { 10, 3.4, 0.2 }, color = DARK }, -- the mission board
    { "box", at = { 0, 4.55, d / 2 - 0.3 }, size = { 10.4, 0.3, 0.3 }, color = STEEL },
    { "taper", at = { 0, 0.5, d / 2 - 2.4 }, size = { 5, 1.0, 0.8 }, top = { 4.8, 0.5 }, color = DARK }, -- its desk
    { "box", at = { 0, 1.02, d / 2 - 2.4 }, size = { 1.2, 0.04, 0.4 }, color = SCREEN, glow = true },
  }
  for i = -1, 1 do -- three contracts on the board
    add(p, { "box", at = { i * 3.2, 2.7, d / 2 - 0.37 }, size = { 2.8, 2.6, 0.03 }, color = { 0.1, 0.32, 0.42 }, glow = true },
      { "box", at = { i * 3.2, 3.6, d / 2 - 0.4 }, size = { 2.2, 0.12, 0.02 }, color = SCREEN, glow = true },
      { "box", at = { i * 3.2 - 0.3, 3.2, d / 2 - 0.4 }, size = { 1.6, 0.08, 0.02 }, color = WARN, glow = true })
  end
  for _, sx in ipairs({ -1, 1 }) do
    for _, z in ipairs({ -d / 4, d / 8 }) do -- benches back to back, a planter between them
      add(p, { "box", at = { sx * 7, 0.25, z - 0.6 }, size = { 3.2, 0.5, 0.7 }, color = WOOD }, { "box", at = { sx * 7, 0.25, z + 0.6 }, size = { 3.2, 0.5, 0.7 }, color = WOOD },
        { "box", at = { sx * 7, 0.6, z }, size = { 3.2, 0.9, 0.2 }, color = DARK },
        { "box", at = { sx * 10, 0.35, z }, size = { 1.4, 0.7, 1.4 }, color = STEEL }, { "box", at = { sx * 10, 1.3, z }, size = { 1.0, 1.2, 1.0 }, color = LEAF })
    end
    for _, z in ipairs({ -d / 2 + 4, 0, d / 2 - 6 }) do -- the Makers' columns
      add(p, { "lathe", axis = "y", at = { sx * 13, 0, z }, stations = { { 0, 1.0 }, { 0.6, 0.7 }, { 8.2, 0.7 }, { 8.9, 1.1 } }, sides = 10, color = { 0.82, 0.83, 0.86 } })
    end
    -- stalls along the side walls: a counter, an awning, a lit sign
    for k, z in ipairs({ -d / 2 + 7, d / 2 - 9 }) do
      local c = ({ { 0.7, 0.3, 0.2 }, { 0.2, 0.45, 0.6 } })[(k + (sx > 0 and 1 or 0)) % 2 + 1]
      add(p, { "box", at = { sx * (w / 2 - 1.2), 0.5, z }, size = { 1.6, 1.0, 4 }, color = STEEL },
        { "taper", at = { sx * (w / 2 - 1.6), 2.6, z }, size = { 2.6, 0.3, 4.4 }, top = { 2.6, 4.4 }, shift = { sx * 0.4, 0 }, color = c },
        { "box", at = { sx * (w / 2 - 0.2), 3.4, z }, size = { 0.06, 0.5, 2.4 }, color = LAMP, glow = true })
    end
    if sx > 0 then -- the yard's desk: a screen on its counter, an amber sign (yard.lua)
      add(p, { "box", at = { w / 2 - 2.05, 1.05, d / 2 - 9 }, size = { 0.04, 0.5, 1.6 }, color = SCREEN, glow = true },
        { "box", at = { w / 2 - 0.25, 3.4, d / 2 - 9 }, size = { 0.06, 0.4, 2.6 }, color = WARN, glow = true })
    end
  end
  return p
end })

rooms.register("lift", { lights = function(w, d) return {
  { 0, 3.0, 0, { 0.95, 0.9, 0.8 }, 4, 8, true }, { w / 2 - 0.6, 2.6, -2, { 0.4, 0.8, 1 }, 1.2, 4 }, { w / 2 - 0.6, 2.6, 2, { 1, 0.7, 0.35 }, 1.2, 4 } } end,
  parts = function(w, d)
  local p = {}
  for _, at in ipairs({ { -2, SCREEN }, { 2, WARN } }) do -- (up: cyan, down: amber)
    local z, light = at[1], at[2]
    add(p, { "box", at = { w / 2 - 0.15, 1.3, z }, size = { 0.3, 2.6, 2.0 }, color = DARK }, -- the car's doors in a frame
      { "box", at = { w / 2 - 0.32, 1.2, z }, size = { 0.04, 2.4, 0.04 }, color = STEEL }, -- (the doors' seam)
      { "box", at = { w / 2 - 0.32, 2.55, z }, size = { 0.05, 0.06, 1.9 }, color = light, glow = true },
      { "box", at = { w / 2 - 0.32, 1.3, z - 0.97 }, size = { 0.05, 2.5, 0.06 }, color = light, glow = true },
      { "box", at = { w / 2 - 0.32, 1.3, z + 0.97 }, size = { 0.05, 2.5, 0.06 }, color = light, glow = true },
      { "taper", at = { w / 2 - 0.33, 2.85, z }, size = { 0.04, 0.3, 0.4 }, top = { 0.04, 0.02 }, color = light, glow = true }) -- an arrow
  end
  add(p, { "box", at = { w / 2 - 0.3, 1.2, 0 }, size = { 0.1, 0.4, 0.25 }, color = STEEL }, -- the call panel
    { "box", at = { w / 2 - 0.36, 1.25, 0 }, size = { 0.02, 0.08, 0.08 }, color = SCREEN, glow = true },
    { "box", at = { w / 2 - 0.36, 1.12, 0 }, size = { 0.02, 0.08, 0.08 }, color = WARN, glow = true },
    { "box", at = { -w / 2 + 0.6, 0.45, 0 }, size = { 0.5, 0.45, 3.0 }, color = FABRIC }) -- a bench by the door's wall
  return p
end })

-- The places a crew lives in (crews spec, design §6b): where people eat, unwind, learn and trade. spots(w, d): where
-- people are drawn ({x, z, yaw, "sit" | "stand"} in the room's frame; yaw 0 along +z, pi / 2 towards +x), seats first.
local function seat(p, spots, x, z, yaw) -- a chair, its back behind the sitter, facing yaw
  local fx, fz = math.sin(yaw), math.cos(yaw)
  add(p, { "box", at = { x, 0.45, z }, size = { 0.5, 0.08, 0.5 }, color = FABRIC },
    { "box", at = { x - fx * 0.22, 0.75, z - fz * 0.22 }, size = { math.abs(fz) > 0.5 and 0.5 or 0.06, 0.6, math.abs(fz) > 0.5 and 0.06 or 0.5 }, color = FABRIC },
    { "box", at = { x, 0.22, z }, size = { 0.08, 0.44, 0.08 }, color = DARK })
  spots[#spots + 1] = { x, z, yaw, "sit" }
end
local function stand(spots, x, z, yaw) spots[#spots + 1] = { x, z, yaw, "stand" } end
local E, W, N, S = math.pi / 2, -math.pi / 2, 0, math.pi -- (facing +x, -x, +z, -z)

-- Each place's parts and spots from one function (so the two agree): build(w, d) -> parts, spots.
local function place(name, def, build)
  def.parts = function(w, d) return (build(w, d)) end
  def.spots = function(w, d) return select(2, build(w, d)) end
  rooms.register(name, def)
end

place("mess", { fixture = "eat", lights = function(w, d) return { { 0.5, 2.9, 0, { 1, 0.82, 0.6 }, 8, 10, true },
  { w / 2 - 0.5, 2.2, 0, { 1, 0.9, 0.75 }, 2, 5 } } end }, function(w, d)
  local p, s = { { "box", at = { w / 2 - 0.45, 0.5, 0 }, size = { 0.9, 1.0, d - 2 }, color = STEEL }, -- the serving counter
    { "box", at = { w / 2 - 0.45, 1.02, 0 }, size = { 0.95, 0.04, d - 1.9 }, color = WHITE },
    { "box", at = { w / 2 - 0.45, 1.3, 0 }, size = { 0.5, 0.3, d - 2.4 }, color = WARN, glow = true } }, {} -- (the hot plates)
  for _, z in ipairs({ -d / 4 - 0.3, d / 4 + 0.3 }) do -- two long tables, three a side
    add(p, { "box", at = { 0.6, 0.74, z }, size = { 3.6, 0.06, 1.0 }, color = WOOD }, { "box", at = { 0.6, 0.37, z }, size = { 3.2, 0.74, 0.12 }, color = DARK })
    for i = -1, 1 do seat(p, s, 0.6 + i * 1.1, z - 0.8, N) seat(p, s, 0.6 + i * 1.1, z + 0.8, S) end
  end
  stand(s, w / 2 - 1.3, -1, E) stand(s, w / 2 - 1.3, 1.2, E)
  return p, s
end)

place("café", { lights = function(w, d) return { { 0, 2.8, 0, { 1, 0.75, 0.5 }, 6, 9, true }, { w / 2 - 0.5, 2.0, 0, { 1, 0.85, 0.6 }, 2, 4 } } end },
  function(w, d)
  local p, s = { { "box", at = { w / 2 - 0.5, 0.5, 0 }, size = { 1.0, 1.0, d / 2 }, color = WOOD }, -- the counter and its machine
    { "box", at = { w / 2 - 0.4, 1.2, -d / 8 }, size = { 0.5, 0.4, 0.4 }, color = STEEL } }, {}
  for _, at in ipairs({ { -0.5, -d / 4 }, { -0.5, d / 4 }, { 1.8, -d / 4 }, { 1.8, d / 4 } }) do -- small round tables, two chairs each
    add(p, { "lathe", axis = "y", at = { at[1], 0, at[2] }, stations = { { 0, 0.2 }, { 0.7, 0.06 }, { 0.72, 0.45 }, { 0.76, 0.45 } }, sides = 12, cap = true, color = WOOD })
    seat(p, s, at[1] - 0.7, at[2], E) seat(p, s, at[1] + 0.7, at[2], W)
  end
  stand(s, w / 2 - 1.3, d / 8, E)
  return p, s
end)
rooms.types.restaurant = rooms.types["café"]

place("bar", { lights = function(w, d) return { { 0, 2.8, 0, { 1, 0.55, 0.35 }, 4, 9, true }, { w / 2 - 0.6, 1.6, 0, { 0.5, 0.6, 1 }, 2.5, 5 } } end },
  function(w, d)
  local p, s = { { "box", at = { w / 2 - 1.4, 0.55, 0 }, size = { 0.6, 1.1, d - 2.5 }, color = DARK }, -- the bar and its top
    { "box", at = { w / 2 - 1.4, 1.12, 0 }, size = { 0.7, 0.05, d - 2.4 }, color = WOOD },
    { "box", at = { w / 2 - 0.2, 1.6, 0 }, size = { 0.4, 1.4, d - 2.5 }, color = STEEL } }, {} -- the back shelf
  for i = -3, 3 do add(p, { "box", at = { w / 2 - 0.25, 1.75, i * 0.8 }, size = { 0.1, 0.3, 0.1 }, color = i % 2 == 0 and WARN or SCREEN, glow = true }) end
  for i = -2, 2 do -- stools along the bar
    add(p, { "lathe", axis = "y", at = { w / 2 - 2.1, 0, i * 0.9 }, stations = { { 0, 0.18 }, { 0.72, 0.05 }, { 0.74, 0.2 }, { 0.8, 0.2 } }, sides = 8, cap = true, color = STEEL })
    s[#s + 1] = { w / 2 - 2.1, i * 0.9, E, "sit", seat = 0.8 }
  end
  for _, z in ipairs({ -d / 3, d / 3 }) do -- standing tables
    add(p, { "lathe", axis = "y", at = { -0.8, 0, z }, stations = { { 0, 0.25 }, { 1.05, 0.06 }, { 1.07, 0.4 }, { 1.1, 0.4 } }, sides = 10, cap = true, color = DARK })
    stand(s, -1.4, z, E) stand(s, -0.2, z, W)
  end
  return p, s
end)

place("lounge", { lights = function(w, d) return { { 0, 2.9, 0, { 1, 0.8, 0.6 }, 5, 9, true }, { w / 2 - 0.1, 1.6, 0, { 0.3, 0.7, 1 }, 1.5, 4 } } end },
  function(w, d)
  local p, s = { { "box", at = { w / 2 - 0.08, 1.6, 0 }, size = { 0.05, 1.2, 2.4 }, color = SCREEN, glow = true }, -- the wall screen
    { "box", at = { 1.3, 0.22, 0 }, size = { 1.0, 0.44, 1.6 }, color = WOOD } }, {} -- a low table
  for _, z in ipairs({ -1.6, 1.6 }) do -- sofas either side of the table
    add(p, { "box", at = { 1.3, 0.22, z }, size = { 2.4, 0.44, 0.9 }, color = FABRIC }, { "box", at = { 1.3, 0.65, z + (z > 0 and 0.35 or -0.35) }, size = { 2.4, 0.6, 0.2 }, color = FABRIC })
    for _, x in ipairs({ 0.7, 1.9 }) do s[#s + 1] = { x, z, z > 0 and S or N, "sit", seat = 0.44 } end
  end
  stand(s, -1.5, -d / 3, E)
  return p, s
end)
rooms.types["rec room"] = rooms.types.lounge

place("gym", { lights = function(w, d) return { { 0, 3.0, 0, { 0.92, 0.97, 1 }, 7, 10, true } } end }, function(w, d)
  local p, s = { { "box", at = { -0.5, 0.02, 0 }, size = { 2.6, 0.04, d - 3 }, color = { 0.28, 0.32, 0.36 } } }, {} -- the mats
  for i = -1, 1 do -- treadmills along the far wall
    add(p, { "box", at = { w / 2 - 1.1, 0.12, i * 2.2 }, size = { 0.8, 0.24, 1.8 }, color = DARK },
      { "box", at = { w / 2 - 0.65, 1.1, i * 2.2 }, size = { 0.1, 0.2, 0.7 }, color = SCREEN, glow = true })
    stand(s, w / 2 - 1.1, i * 2.2, E)
  end
  add(p, { "box", at = { 1.4, 0.7, d / 2 - 0.5 }, size = { 2.0, 1.4, 0.4 }, color = STEEL }) -- the weight rack
  stand(s, -0.5, -1.5, E) stand(s, -0.5, 1.5, W) stand(s, 1.4, d / 2 - 1.3, S)
  return p, s
end)

place("court", { height = 7, lights = function(w, d) return { { 0, 6.6, 0, { 0.95, 0.97, 1 }, 25, 16, true } } end }, function(w, d)
  local p, s = {}, {}
  local LINE = { 0.9, 0.85, 0.6 }
  add(p, { "box", at = { 0.8, 0.01, 0 }, size = { w - 5, 0.02, d - 3 }, color = { 0.3, 0.45, 0.55 } }, -- the court and its lines
    { "box", at = { 0.8, 0.025, 0 }, size = { w - 5, 0.01, 0.08 }, color = LINE },
    { "box", at = { 0.8, 0.025, -d / 2 + 1.5 }, size = { w - 5, 0.01, 0.08 }, color = LINE },
    { "box", at = { 0.8, 0.025, d / 2 - 1.5 }, size = { w - 5, 0.01, 0.08 }, color = LINE })
  for _, z in ipairs({ -d / 2 + 1, d / 2 - 1 }) do -- the hoops
    add(p, { "strut", from = { 0.8, 0, z }, to = { 0.8, 3.0, z }, size = { 0.12, 0.12 }, color = STEEL },
      { "torus", at = { 0.8, 3.0, z + (z > 0 and -0.4 or 0.4) }, axis = "y", r = 0.23, tube = 0.02, sides = 4, segments = 12, color = WARN })
  end
  for i = 0, 3 do -- players, and a bench of watchers by the wall
    stand(s, -w / 2 + 6 + (i % 2) * (w - 9), -d / 4 + (i // 2) * d / 2, i % 2 == 0 and E or W)
    seat(p, s, w / 2 - 0.7, -d / 3 + i * 1.2, W)
  end
  return p, s
end)
rooms.types.arena = rooms.types.court

place("pool", { height = 6, lights = function(w, d) return { { 0, 5.6, 0, { 0.85, 0.95, 1 }, 20, 15, true }, { 1, 0.3, 0, { 0.3, 0.7, 1 }, 4, 8 } } end },
  function(w, d)
  local p, s = { { "box", at = { 1.5, 0.03, 0 }, size = { w - 7, 0.06, d - 6 }, color = { 0.2, 0.55, 0.75 }, glow = true } }, {} -- the water
  for i = 0, 4 do -- loungers along the near side
    local z = -d / 2 + 2 + i * (d - 4) / 4
    add(p, { "box", at = { -w / 2 + 2.6, 0.2, z }, size = { 1.8, 0.1, 0.7 }, color = WHITE })
    s[#s + 1] = { -w / 2 + 2.6, z, E, "sit", seat = 0.25 }
  end
  stand(s, w / 2 - 1.5, 0, W) stand(s, -w / 2 + 4, -d / 2 + 1.5, N)
  return p, s
end)

place("park", { height = 9, lights = function(w, d) return { { 0, 8.4, 0, { 1, 0.95, 0.8 }, 40, 22, true }, { -w / 4, 8.4, d / 4, { 1, 0.95, 0.8 }, 20, 16 } } end },
  function(w, d)
  local p, s = { { "box", at = { 1, 0.03, 0 }, size = { w - 4, 0.06, d - 2 }, color = { 0.32, 0.55, 0.26 } }, -- the lawn and the path
    { "box", at = { 0, 0.07, 0 }, size = { 1.6, 0.02, d - 2 }, color = { 0.62, 0.58, 0.5 } } }, {}
  for i = 0, 5 do -- trees, a bench under each
    local x, z = (i % 2 == 0 and -1 or 1) * (w / 4 + 1), -d / 2 + 4 + (i // 2) * (d - 8) / 2
    add(p, { "strut", from = { x, 0, z }, to = { x, 3.4, z }, size = { 0.4, 0.4 }, color = WOOD }, { "ball", at = { x, 4.6, z }, r = 2, sides = 10, color = LEAF },
      { "box", at = { x - 1.6 * (x > 0 and 1 or -1), 0.22, z }, size = { 0.5, 0.44, 1.8 }, color = WOOD })
    s[#s + 1] = { x - 1.6 * (x > 0 and 1 or -1), z + 0.4, x > 0 and W or E, "sit", seat = 0.44 }
    stand(s, 0.9, z + 2, i % 2 == 0 and N or S)
  end
  return p, s
end)

place("cinema", { height = 6, lights = function(w, d) return { { 0, 5.5, -d / 2 + 2, { 1, 0.75, 0.55 }, 4, 12, true },
  { 0, 3, d / 2 - 0.5, { 0.6, 0.7, 1 }, 6, 12 } } end }, function(w, d)
  local p, s = { { "box", at = { 0.8, 3.0, d / 2 - 0.1 }, size = { w - 3, 3.6, 0.05 }, color = { 0.55, 0.62, 0.75 }, glow = true } }, {} -- the screen
  for r = 0, 2 do -- rows of seats facing it, an aisle by the door
    for i = 0, 4 do seat(p, s, -w / 2 + 3 + i * (w - 5) / 4, -d / 2 + 2 + r * 2, N) end
  end
  return p, s
end)
rooms.types.theatre = rooms.types.cinema

place("school", { lights = function(w, d) return { { 0, 3.0, 0, { 1, 0.95, 0.85 }, 8, 10, true } } end }, function(w, d)
  local p, s = { { "box", at = { 0.8, 1.6, d / 2 - 0.08 }, size = { 4, 1.2, 0.05 }, color = { 0.15, 0.3, 0.25 } }, -- the board
    { "box", at = { 0.8, 0.4, d / 2 - 1.4 }, size = { 1.4, 0.8, 0.6 }, color = WOOD } }, {} -- the teacher's desk
  stand(s, 0.8, d / 2 - 0.8, S)
  for r = 0, 2 do -- pupils' desks in rows
    for i = 0, 2 do
      local x, z = -0.6 + i * 1.6, -d / 2 + 1.6 + r * 1.6
      add(p, { "box", at = { x, 0.33, z + 0.55 }, size = { 0.9, 0.66, 0.5 }, color = WOOD })
      seat(p, s, x, z, N)
    end
  end
  return p, s
end)

place("playground", { height = 6, lights = function(w, d) return { { 0, 5.6, 0, { 1, 0.95, 0.85 }, 18, 14, true } } end },
  function(w, d)
  local p, s = { { "box", at = { 1, 0.03, 0 }, size = { w - 4, 0.06, d - 2 }, color = { 0.55, 0.35, 0.25 } }, -- the soft floor
    { "box", at = { 2, 0.15, -d / 4 }, size = { 3, 0.3, 3 }, color = { 0.85, 0.78, 0.55 } }, -- the sandpit
    { "taper", at = { 2, 0.8, d / 4 }, size = { 0.8, 1.6, 3.0 }, top = { 0.8, 0.2 }, shift = { 0, 1.4 }, color = WARN }, -- the slide
    { "strut", from = { -0.8, 0, d / 4 - 1.2 }, to = { -0.8, 2.4, d / 4 - 1.2 }, size = { 0.1, 0.1 }, color = STEEL }, -- the swings' frame
    { "strut", from = { -0.8, 0, d / 4 + 1.2 }, to = { -0.8, 2.4, d / 4 + 1.2 }, size = { 0.1, 0.1 }, color = STEEL },
    { "strut", from = { -0.8, 2.4, d / 4 - 1.2 }, to = { -0.8, 2.4, d / 4 + 1.2 }, size = { 0.1, 0.1 }, color = STEEL } }, {}
  for i = 0, 2 do seat(p, s, w / 2 - 0.7, -d / 3 + i * 1.2, W) end -- (the grown-ups' bench)
  for i = 0, 5 do stand(s, 0.4 + (i % 3) * 1.6, -d / 4 + (i // 3) * d / 2 + (i % 2) * 0.8, i * 1.1) end
  return p, s
end)

place("market", { height = 6, lights = function(w, d) return { { 0, 5.4, 0, { 1, 0.88, 0.7 }, 16, 14, true } } end }, function(w, d)
  local p, s = {}, {}
  for k = 0, 3 do -- stalls with awnings along the far wall
    local z = -d / 2 + 2.5 + k * (d - 5) / 3
    local c = ({ { 0.7, 0.3, 0.2 }, { 0.2, 0.45, 0.6 }, { 0.6, 0.55, 0.2 }, { 0.3, 0.5, 0.3 } })[k + 1]
    add(p, { "box", at = { w / 2 - 1.2, 0.5, z }, size = { 1.6, 1.0, 3 }, color = STEEL },
      { "taper", at = { w / 2 - 1.6, 2.6, z }, size = { 2.6, 0.3, 3.4 }, top = { 2.6, 3.4 }, shift = { 0.4, 0 }, color = c })
    stand(s, w / 2 - 0.5, z, W) stand(s, w / 2 - 2.6, z + 0.5, E)
  end
  return p, s
end)

place("library", { lights = function(w, d) return { { 0.5, 2.8, 0, { 1, 0.85, 0.65 }, 5, 9, true } } end }, function(w, d)
  local p, s = {}, {}
  add(p, { "box", at = { w / 2 - 0.25, 1.1, 0 }, size = { 0.5, 2.2, d - 1 }, color = WOOD }) -- the shelves
  for _, z in ipairs({ -d / 4, d / 4 }) do -- reading tables
    add(p, { "box", at = { 1.2, 0.72, z }, size = { 1.6, 0.06, 1.0 }, color = WOOD }, { "box", at = { 1.2, 0.36, z }, size = { 0.12, 0.72, 0.8 }, color = DARK })
    seat(p, s, 0.1, z, E) seat(p, s, 2.3, z, W)
  end
  return p, s
end)
rooms.types["quiet room"] = rooms.types.library
rooms.types.clinic = rooms.types["med bay"]

-- The biotope: a hall of growing beds, fruit trees and a water channel under grow lights, where food is harvested.
rooms.register("biotope", { lights = function(w, d) return { -- grow lights high over the beds, the sun-warm hall light, the channel's shimmer
  { w / 4, 8.2, 0, { 1, 0.8, 0.9 }, 30, 18, true }, { -w / 4, 8.2, -d / 4, { 1, 0.92, 0.7 }, 20, 16 },
  { -w / 4, 8.2, d / 4, { 1, 0.92, 0.7 }, 20, 16 }, { -w / 4, 0.6, 0, { 0.3, 0.7, 1 }, 1.5, 6 } } end, fixture = "harvest", height = 9, parts = function(w, d)
  local p = {
    { "box", at = { 0, 0.04, 0 }, size = { 1.2, 0.08, d - 2 }, color = { 0.55, 0.5, 0.42 } }, -- the path
    { "box", at = { -w / 4, 0.12, 0 }, size = { 0.8, 0.2, d - 6 }, color = { 0.2, 0.45, 0.6 }, glow = true }, -- the channel
  }
  for i = 0, 3 do -- growing beds with their crops
    local x = 2.5 + i * (w / 2 - 3) / 4
    add(p, { "box", at = { x, 0.3, 0 }, size = { 1.6, 0.6, d - 6 }, color = SOIL },
      { "box", at = { x, 0.75, 0 }, size = { 1.3, 0.3, d - 6.4 }, color = i % 2 == 0 and GREEN or LEAF },
      { "box", at = { x, 8.6, 0 }, size = { 0.3, 0.08, d - 4 }, color = GROW, glow = true }) -- grow lights
  end
  for i = 0, 5 do -- fruit trees along the far side
    local z = -d / 2 + 4 + i * (d - 8) / 5
    local x = -w / 2 + 3 + (i % 2) * 2
    add(p, { "strut", from = { x, 0, z }, to = { x, 3.2, z }, size = { 0.35, 0.35 }, color = WOOD },
      { "ball", at = { x, 4.2, z }, r = 1.6, sides = 10, color = LEAF },
      { "ball", at = { x + 0.6, 3.6, z + 0.4 }, r = 0.15, color = { 1, 0.55, 0.15 } })
  end
  return p
end })

return rooms

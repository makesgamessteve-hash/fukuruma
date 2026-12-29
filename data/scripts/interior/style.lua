-- The look of the dolls' insides (interior-style spec): human fittings in a Maker shell. Nobody built the dolls; people
-- found them and moved in. So the structure is the Makers': pale ribbed walls, and every doorway a set of nested
-- arches (the carving of CONCEPT 3.2). On top of it, bolted on, is what people brought: painted panels with the doll's
-- livery, tiles, wood and carpet, lamps, pipes and cables, shelves with their things, pictures.
-- A doll takes part when its definition has style = {livery = hue 0..1}. Presentation only: nothing here changes where
-- the Commander can walk. Surfaces are shader patterns (gbuffer.glsl, by kind): 1 floor plates, 3 ceiling panels,
-- 5 Maker shell, 6 Maker floor, 7 painted cladding, 8 carpet, 9 tiles, 10 wood, 11 grating; pictures are 12 a
-- painting, 13 a mural, 14 a sign.
local dolls = require("dolls")

local style = {}

style.CLAD = 1.35 -- metres: how high people's cladding reaches up the Makers' walls (a wainscot: the shell shows above)
style.LAMPS = { power = 0.32, tint = { 1, 0.97, 0.93 }, rest = 0.3, ambient = { 0.86, 0.9, 1 }, ambient_power = 0.16 } -- (visual-style: soft lamps, a bright cool fill)
local SHELL, SHELL_FLOOR = { 0.64, 0.66, 0.69 }, { 0.5, 0.52, 0.55 }
local BRONZE, COPPER, CABLE = { 0.78, 0.8, 0.83 }, { 0.72, 0.56, 0.42 }, { 0.32, 0.34, 0.38 } -- (BRONZE: the arches, now pale titanium)
local STEEL, DARK, WHITE, WOOD = { 0.68, 0.7, 0.73 }, { 0.42, 0.44, 0.48 }, { 0.9, 0.91, 0.92 }, { 0.74, 0.72, 0.68 } -- (WOOD: a pale composite)
local LEAF, POT, STRIP = { 0.26, 0.5, 0.24 }, { 0.6, 0.36, 0.26 }, { 1, 0.8, 0.5 }

-- Each room type's surfaces {kind, colour}, its height, its window {width, sill, top} in the hull-side wall, and the
-- sign by its door (the pictogram's number). A room without a wall entry shows the bare shell.
style.ROOMS = {
  galley = { floor = { 9, { 0.66, 0.68, 0.7 } }, wall = { 9, { 0.9, 0.91, 0.92 } }, window = { 3.2, 1.05, 2.1 }, sign = 0 },
  quarters = { floor = { 8, { 0.46, 0.52, 0.6 } }, wall = { 7, { 0.86, 0.87, 0.89 } }, height = 2.9, window = { 2.4, 0.9, 2.0 }, sign = 1 },
  bath = { floor = { 9, { 0.62, 0.72, 0.76 } }, wall = { 9, { 0.84, 0.9, 0.92 } }, height = 2.9, window = { 1.4, 1.7, 2.2 }, sign = 2 },
  ["med bay"] = { floor = { 1, { 0.62, 0.66, 0.68 } }, wall = { 7, { 0.88, 0.9, 0.9 } }, window = { 2.0, 1.2, 2.1 }, sign = 3 },
  ["engine room"] = { floor = { 11, { 0.55, 0.57, 0.6 } }, height = 4.6, sign = 4 },
  ["cargo deck"] = { floor = { 1, { 0.52, 0.54, 0.57 } }, height = 4.2, sign = 5 },
  ["suit bay"] = { floor = { 11, { 0.55, 0.57, 0.6 } }, wall = { 7, { 0.82, 0.83, 0.86 } }, height = 4.8, sign = 6 },
  workshop = { floor = { 1, { 0.52, 0.53, 0.55 } }, wall = { 7, { 0.78, 0.8, 0.82 } }, height = 3.8, sign = 7 },
  lab = { floor = { 9, { 0.6, 0.64, 0.66 } }, wall = { 7, { 0.82, 0.86, 0.88 } }, window = { 2.0, 1.2, 2.1 }, sign = 8 },
  ["life support"] = { floor = { 11, { 0.55, 0.58, 0.57 } }, height = 4.0, sign = 9 },
  ["drone bay"] = { floor = { 1, { 0.52, 0.54, 0.57 } }, height = 4.2, sign = 10 },
  biotope = { sign = 11 },
  ["clone bay"] = { floor = { 9, { 0.5, 0.6, 0.62 } }, wall = { 7, { 0.8, 0.86, 0.86 } }, sign = 12 },
  lift = { floor = { 1, { 0.55, 0.56, 0.58 } }, sign = 13 },
  concourse = { wall = { 7, { 0.88, 0.89, 0.9 } }, height = 9 }, -- (Harbour's hall: the dolls' definitions give its size)
  ["makers bridge"] = { height = 14 }, -- (Harbour's hidden bridge: the bare shell)
}

-- The style of a doll kind (its definition's), or nil: the plain look.
function style.of(kind) return kind and dolls.by_id[kind] and dolls.by_id[kind].style or nil end

-- Room r's surfaces under style st: floor, wall (the cladding; nil: bare shell), ceiling, shell (each {kind, colour}).
function style.surfaces(r)
  local t = style.ROOMS[r.type] or {}
  if r.name == "corridor" or r.name == "doorway" or r.name == "passage" then
    return { 6, SHELL_FLOOR }, { 7, { 0.84, 0.85, 0.87 } }, { 5, SHELL }, { 5, SHELL }
  end
  if r.docked then return { 1, { 0.5, 0.52, 0.55 } }, nil, { 15, { 0.6, 0.62, 0.65 } }, { 15, { 0.68, 0.7, 0.73 } } end -- (a hangar: people's steel cladding on the Makers' ribs, at the hall's scale)
  if r.type == "biotope" then return { 1, { 0.36, 0.3, 0.22 } }, nil, { 5, SHELL }, { 5, SHELL } end -- (soil underfoot)
  return t.floor or { 6, SHELL_FLOOR }, t.wall, { 5, SHELL }, { 5, SHELL }
end

function style.height(r) return style.ROOMS[r.type] and style.ROOMS[r.type].height end

-- Room r's window in its hull-side wall: {wall name, from, to (along the wall), sill, top}, or nil.
function style.window(r)
  local t = style.ROOMS[r.type]
  if not (t and t.window and r.side) then return nil end
  local c = (r.z0 + r.z1) / 2
  return { r.side > 0 and "x1" or "x0", c - t.window[1] / 2, c + t.window[1] / 2, t.window[2], t.window[3] }
end

local function add(list, ...)
  for _, p in ipairs({ ... }) do list[#list + 1] = p end
  return list
end

-- A potted plant, a shelf with things on it, a stack of crates (parts, in a room's frame).
local function plant(x, z, h)
  return { "lathe", axis = "y", at = { x, 0, z }, stations = { { 0, 0.16 }, { 0.3, 0.2 } }, sides = 8, color = POT },
    { "strut", from = { x, 0.3, z }, to = { x, h * 0.6, z }, size = { 0.04, 0.04 }, color = { 0.3, 0.24, 0.16 } },
    { "ball", at = { x, h * 0.75, z }, r = h * 0.28, sides = 6, color = LEAF },
    { "ball", at = { x + 0.12, h * 0.55, z + 0.1 }, r = h * 0.18, sides = 6, color = { 0.2, 0.42, 0.2 } }
end
style.plant = plant

local THINGS = { { 0.75, 0.3, 0.25 }, { 0.3, 0.45, 0.7 }, { 0.8, 0.7, 0.3 }, { 0.5, 0.6, 0.5 }, { 0.7, 0.7, 0.72 } }
local function shelf(x, y, z, len, n)
  local p = { { "box", at = { x, y, z }, size = { 0.26, 0.04, len }, color = WOOD },
    { "box", at = { x + 0.1, y - 0.12, z - len / 2 + 0.1 }, size = { 0.04, 0.2, 0.04 }, color = DARK },
    { "box", at = { x + 0.1, y - 0.12, z + len / 2 - 0.1 }, size = { 0.04, 0.2, 0.04 }, color = DARK } }
  for i = 1, n do
    local zi = z - len / 2 + (i - 0.5) * len / n
    local hgt = 0.12 + (i * 7 % 5) * 0.04
    if i % 3 == 0 then add(p, { "lathe", axis = "y", at = { x, y + 0.02, zi }, stations = { { 0, 0.06 }, { hgt, 0.05 }, { hgt + 0.04, 0.02 } }, sides = 8, color = THINGS[i % 5 + 1] })
    else add(p, { "box", at = { x, y + 0.02 + hgt / 2, zi }, size = { 0.16, hgt, len / n * 0.6 }, color = THINGS[i % 5 + 1] }) end
  end
  return p
end

-- The nested arches of a doorway, on the corridor's side of room r's door (room frame: the door at x = -w/2, z = 0),
-- with the status bar over it: green while the door is open, red while it is shut.
local function doorway(w, shut)
  local x, p = -w / 2 - 0.4, {}
  for i, f in ipairs({ { 0.66, 2.4, 0.07 }, { 0.86, 2.62, 0.045 }, { 1.06, 2.84, 0.02 } }) do
    local half, top, proud = f[1], f[2], f[3]
    local c = { BRONZE[1] * (1.1 - i * 0.15), BRONZE[2] * (1.1 - i * 0.15), BRONZE[3] * (1.1 - i * 0.15) }
    add(p, { "box", at = { x - proud / 2, top / 2, -half }, size = { proud, top, 0.12 }, color = c },
      { "box", at = { x - proud / 2, top / 2, half }, size = { proud, top, 0.12 }, color = c },
      { "box", at = { x - proud / 2, top + 0.06, 0 }, size = { proud, 0.12, half * 2 + 0.12 }, color = c })
  end
  add(p, { "box", at = { x - 0.085, 2.46, 0 }, size = { 0.02, 0.05, 0.9 }, color = shut and { 1, 0.2, 0.12 } or { 0.3, 1, 0.5 }, glow = true })
  return p
end

-- What a styled room has beyond its catalog furniture (parts in the room's frame). ctx: what the Commander has found
-- (interior.context: {artifacts, samples}).
function style.parts(r, shut, ctx)
  local w, d = r.x1 - r.x0, r.z1 - r.z0
  if r.type == "makers bridge" then return {} end -- (the Makers' own hall: nothing of people's in it)
  local p = r.door and doorway(w, shut) or {} -- (a hall without a door of its own has no doorway to frame)
  local t, far = r.type, w / 2
  if t == "galley" then
    add(p, plant(-far + 0.6, d / 2 - 0.6, 1.3))
    for _, q in ipairs(shelf(-far + 0.2, 1.5, -d / 2 + 2.2, 2.4, 7)) do p[#p + 1] = q end
    add(p, { "box", at = { 0.3, 0.79, -0.6 }, size = { 0.18, 0.04, 0.18 }, color = WHITE }, -- plates and mugs on the table
      { "box", at = { 0.3, 0.79, 0.5 }, size = { 0.18, 0.04, 0.18 }, color = WHITE },
      { "lathe", axis = "y", at = { 0.62, 0.77, -0.5 }, stations = { { 0, 0.04 }, { 0.1, 0.045 } }, sides = 8, color = { 0.8, 0.35, 0.2 } },
      { "lathe", axis = "y", at = { 0.0, 0.77, 0.7 }, stations = { { 0, 0.04 }, { 0.1, 0.045 } }, sides = 8, color = { 0.25, 0.4, 0.65 } },
      { "lathe", axis = "y", at = { far - 0.5, 0.95, d / 4 }, stations = { { 0, 0.12 }, { 0.16, 0.13 }, { 0.2, 0.05 } }, sides = 10, color = STEEL }, -- a pot
      { "box", at = { far - 0.5, 1.02, d / 4 + 0.8 }, size = { 0.3, 0.16, 0.2 }, color = { 0.85, 0.75, 0.4 } })
  elseif t == "quarters" then
    add(p, plant(-far + 0.5, -d / 2 + 0.6, 1.1))
    for _, q in ipairs(shelf(-far + 0.2, 1.6, d / 2 - 2.0, 2.0, 5)) do p[#p + 1] = q end
    -- the keepsake: nesting dolls in a row on the desk shelf, the smallest missing
    for i = 1, 6 do
      local s = 0.2 - i * 0.022
      add(p, { "lathe", axis = "y", at = { -far + 0.2, 1.24, -d / 2 + 2.2 + i * 0.2 },
        stations = { { 0, s * 0.42 }, { s * 0.5, s * 0.5 }, { s * 0.95, s * 0.3 }, { s * 1.25, s * 0.36 }, { s * 1.5, s * 0.12 } }, sides = 10,
        color = { 0.78 - i * 0.05, 0.22 + i * 0.04, 0.16 + i * 0.02 } })
    end
    add(p, { "box", at = { -far + 0.2, 1.22, -d / 2 + 2.9 }, size = { 0.26, 0.04, 1.8 }, color = WOOD })
    for i = 1, math.min(4, ctx.artifacts or 0) do -- what the ruins gave up, glowing on the sill
      add(p, { "ball", at = { far - 0.25, 1.05, -0.9 + i * 0.36 }, r = 0.07, color = { 0.5, 0.85, 1 }, glow = true })
    end
  elseif t == "bath" then
    add(p, plant(-far + 0.5, d / 2 - 0.6, 0.9),
      { "box", at = { -far + 0.12, 1.3, -d / 2 + 1.6 }, size = { 0.08, 0.5, 0.5 }, color = { 0.8, 0.45, 0.3 } }, -- towels
      { "box", at = { -far + 0.12, 1.3, -d / 2 + 2.3 }, size = { 0.08, 0.5, 0.5 }, color = { 0.35, 0.55, 0.7 } })
  elseif t == "med bay" then
    for _, q in ipairs(shelf(-far + 0.2, 1.5, d / 2 - 2.2, 2.2, 6)) do p[#p + 1] = q end
    add(p, { "box", at = { -far + 0.35, 0.5, -d / 2 + 1.5 }, size = { 0.6, 1.0, 0.9 }, color = WHITE }, -- a cabinet, its lights
      { "box", at = { -far + 0.66, 0.8, -d / 2 + 1.3 }, size = { 0.02, 0.05, 0.05 }, color = { 0.3, 1, 0.5 }, glow = true, blink = 1 },
      { "box", at = { -far + 0.66, 0.8, -d / 2 + 1.5 }, size = { 0.02, 0.05, 0.05 }, color = { 1, 0.6, 0.2 }, glow = true, blink = 2 })
  elseif t == "engine room" then
    add(p, { "box", at = { 0.6, 0.015, -1.9 }, size = { 3.6, 0.02, 0.12 }, color = { 0.9, 0.7, 0.1 } }, -- a line round the reactor
      { "box", at = { 0.6, 0.015, 1.9 }, size = { 3.6, 0.02, 0.12 }, color = { 0.9, 0.7, 0.1 } },
      { "box", at = { -1.2, 0.015, 0 }, size = { 0.12, 0.02, 3.9 }, color = { 0.9, 0.7, 0.1 } },
      { "strut", from = { -far + 0.4, 0, -d / 2 + 0.5 }, to = { -far + 0.4, 4.4, -d / 2 + 0.5 }, size = { 0.22, 0.22 }, color = COPPER },
      { "strut", from = { -far + 0.4, 4.2, -d / 2 + 0.5 }, to = { far - 0.4, 4.2, -d / 2 + 0.5 }, size = { 0.22, 0.22 }, color = COPPER },
      { "strut", from = { -far + 0.4, 3.6, d / 2 - 0.5 }, to = { far - 0.4, 3.6, d / 2 - 0.5 }, size = { 0.14, 0.14 }, color = STEEL },
      { "box", at = { -far + 0.5, 0.6, d / 2 - 1.2 }, size = { 0.7, 1.2, 1.0 }, color = { 0.75, 0.2, 0.15 } }, -- a tool chest
      { "box", at = { -far + 0.86, 1.0, d / 2 - 1.2 }, size = { 0.02, 0.08, 0.6 }, color = { 0.3, 0.8, 1 }, glow = true, blink = 1 },
      { "box", at = { -far + 0.3, 3.0, 0.9 }, size = { 0.05, 0.3, 0.5 }, color = { 1, 0.5, 0.15 }, glow = true, blink = 2 })
  elseif t == "cargo deck" then
    for i = 0, 5 do -- stacked crates, strapped
      local x, z = far - 1.0 - (i % 2) * 1.3, -d / 2 + 1.2 + (i // 2) * 1.5
      local c = ({ { 0.5, 0.42, 0.28 }, { 0.3, 0.42, 0.5 }, { 0.55, 0.3, 0.22 } })[i % 3 + 1]
      add(p, { "box", at = { x, 0.5, z }, size = { 1.0, 1.0, 1.0 }, color = c }, { "box", at = { x, 0.5, z }, size = { 1.02, 0.08, 1.02 }, color = DARK })
      if i % 3 == 0 then add(p, { "box", at = { x, 1.4, z }, size = { 0.8, 0.8, 0.8 }, color = { 0.72, 0.72, 0.7 } }) end
    end
    add(p, { "box", at = { -0.7, 0.015, 0 }, size = { 0.1, 0.02, d - 1.5 }, color = { 0.9, 0.7, 0.1 } }, -- the lane's edges
      { "box", at = { 0.7, 0.015, 0 }, size = { 0.1, 0.02, d - 1.5 }, color = { 0.9, 0.7, 0.1 } })
  elseif t == "suit bay" then
    add(p, { "box", at = { far - 0.12, 1.4, -d / 2 + 2.1 }, size = { 0.08, 1.4, 1.2 }, color = { 0.14, 0.2, 0.26 } }, -- the suit's diagnostics
      { "box", at = { far - 0.17, 1.6, -d / 2 + 2.1 }, size = { 0.02, 0.9, 1.0 }, color = { 0.2, 0.6, 0.8 }, glow = true },
      { "box", at = { far - 0.18, 1.1, -d / 2 + 1.75 }, size = { 0.02, 0.06, 0.06 }, color = { 0.3, 1, 0.5 }, glow = true, blink = 1 },
      { "box", at = { far - 0.18, 1.1, -d / 2 + 1.9 }, size = { 0.02, 0.06, 0.06 }, color = { 1, 0.6, 0.2 }, glow = true, blink = 2 },
      { "box", at = { far - 0.2, 0.9, d / 2 - 1.4 }, size = { 0.3, 1.8, 1.4 }, color = DARK }) -- a rack of filter cartridges
    for row = 0, 3 do
      for col = 0, 4 do
        add(p, { "lathe", axis = "x", at = { far - 0.4, 0.35 + row * 0.42, d / 2 - 1.95 + col * 0.27 }, stations = { { 0, 0.08 }, { 0.22, 0.08 } }, sides = 8,
          color = (row * 5 + col) % 4 == 0 and { 0.5, 0.5, 0.48 } or { 0.9, 0.75, 0.2 } })
      end
    end
    add(p, { "box", at = { -far + 0.06, 1.5, -d / 2 + 2.6 }, size = { 0.04, 1.2, 1.8 }, color = { 0.6, 0.63, 0.67 } }) -- the tool board
    for i = 0, 5 do
      add(p, { "box", at = { -far + 0.12, 1.3 + (i % 2) * 0.45, -d / 2 + 1.9 + (i // 2) * 0.55 }, size = { 0.06, 0.35, 0.06 }, color = THINGS[i % 5 + 1] })
    end
    add(p, { "box", at = { -far + 0.3, 1.0, d / 2 - 1.2 }, size = { 0.5, 2.0, 1.6 }, color = { 0.72, 0.74, 0.78 } }, -- lockers
      { "box", at = { -far + 0.56, 1.5, d / 2 - 1.6 }, size = { 0.02, 0.1, 0.3 }, color = WHITE },
      { "box", at = { -far + 0.56, 1.5, d / 2 - 0.8 }, size = { 0.02, 0.1, 0.3 }, color = WHITE },
      { "box", at = { -far + 0.4, 0.25, -d / 2 + 1.2 }, size = { 0.6, 0.5, 1.4 }, color = WOOD }) -- a bench
  elseif t == "workshop" or t == "lab" then
    for _, q in ipairs(shelf(-far + 0.2, 1.5, d / 2 - 2.2, 2.4, 8)) do p[#p + 1] = q end
    for _, q in ipairs(shelf(-far + 0.2, 1.95, d / 2 - 2.2, 2.4, 6)) do p[#p + 1] = q end
    add(p, plant(-far + 0.5, -d / 2 + 0.6, 1.0),
      { "box", at = { -far + 0.66, 1.1, -d / 2 + 1.8 }, size = { 0.02, 0.3, 0.5 }, color = { 0.3, 0.8, 1 }, glow = true, blink = 1 })
  elseif t == "life support" or t == "drone bay" or t == "clone bay" then
    add(p, { "strut", from = { -far + 0.4, 0, -d / 2 + 0.5 }, to = { -far + 0.4, 3.6, -d / 2 + 0.5 }, size = { 0.2, 0.2 }, color = COPPER },
      { "strut", from = { -far + 0.4, 3.5, -d / 2 + 0.5 }, to = { far - 0.4, 3.5, -d / 2 + 0.5 }, size = { 0.2, 0.2 }, color = COPPER },
      { "box", at = { -far + 0.3, 2.6, 1.6 }, size = { 0.05, 0.3, 0.5 }, color = { 0.3, 1, 0.5 }, glow = true, blink = 2 })
  end
  for _, q in ipairs(style.clutter(r, 7)) do p[#p + 1] = q end -- small things along the walls by the door
  local win = style.ROOMS[t] and style.ROOMS[t].window
  if win then -- the window's frame: a sill to put things on, and two mullions
    add(p, { "box", at = { far - 0.12, win[2] - 0.03, 0 }, size = { 0.3, 0.06, win[1] + 0.2 }, color = WOOD })
    for _, z in ipairs({ -win[1] / 6, win[1] / 6 }) do
      add(p, { "box", at = { far - 0.02, (win[2] + win[3]) / 2, z }, size = { 0.06, win[3] - win[2], 0.06 }, color = DARK })
    end
  end
  return p
end

-- The catalog furniture a window would be hidden behind (cupboards on the hull-side wall) is left out.
function style.keep(r, part)
  local win = style.ROOMS[r.type] and style.ROOMS[r.type].window
  if not win or part[1] ~= "box" or part.glow then return true end
  local a, s, w = part.at, part.size, r.x1 - r.x0
  local hits = a[1] + s[1] / 2 > w / 2 - 0.2 and a[2] + s[2] / 2 > win[2] + 0.1 and a[2] - s[2] / 2 < win[3]
    and a[3] + s[3] / 2 > -win[1] / 2 and a[3] - s[3] / 2 < win[1] / 2
  return not hits
end

-- The corridor's fittings (parts in the doll's frame): the Makers' ribs every three metres (not across a doorway),
-- people's pipes and cable tray under the ceiling, and light strips along the floor that show the way.
function style.corridor(r, H)
  local p, len, mid = {}, r.z1 - r.z0, (r.z0 + r.z1) / 2
  local function clear(side, z)
    for _, g in ipairs(r.open and r.open[side] or {}) do
      if z > g[1] - 1.3 and z < g[2] + 1.3 then return false end
    end
    return true
  end
  for z = r.z0 + 1.5, r.z1 - 1, 3 do
    for _, s in ipairs({ { "x0", -1 }, { "x1", 1 } }) do
      if clear(s[1], z) then
        add(p, { "box", at = { s[2] * 1.43, H / 2, z }, size = { 0.14, H, 0.26 }, color = BRONZE },
          { "strut", from = { s[2] * 1.4, 2.3, z }, to = { s[2] * 0.85, H - 0.08, z }, size = { 0.12, 0.2 }, color = BRONZE })
      end
    end
    add(p, { "box", at = { 0, H - 0.09, z }, size = { 3, 0.18, 0.26 }, color = BRONZE })
  end
  for z = r.z0 + 3, r.z1 - 2, 3 do -- between the ribs, where no door is: a wall box, an extinguisher, a crate, a hose
    local h = fk.hash("corridor", z // 1)
    local s = h % 2 == 0 and { "x0", -1 } or { "x1", 1 }
    if clear(s[1], z) then
      local x, kind = s[2] * 1.36, (h // 2) % 4
      if kind == 0 then add(p, { "box", at = { x, 1.5, z }, size = { 0.22, 0.4, 0.3 }, color = { 0.62, 0.64, 0.68 } },
        { "box", at = { x - s[2] * 0.12, 1.6, z }, size = { 0.02, 0.05, 0.05 }, color = { 0.3, 1, 0.5 }, glow = true, blink = h % 2 + 1 },
        { "strut", from = { x, 1.7, z }, to = { x, H - 0.3, z }, size = { 0.03, 0.03 }, color = CABLE })
      elseif kind == 1 then add(p, { "lathe", axis = "y", at = { x, 0.9, z }, stations = { { 0, 0.07 }, { 0.4, 0.07 }, { 0.5, 0.03 } }, sides = 8, color = { 0.8, 0.15, 0.1 } })
      elseif kind == 2 then add(p, { "box", at = { s[2] * 1.33, 0.18, z }, size = { 0.3, 0.36, 0.5 }, color = { 0.62, 0.66, 0.7 } })
      else add(p, { "torus", at = { s[2] * 1.44, 1.3, z }, axis = "x", r = 0.22, tube = 0.04, sides = 5, segments = 12, color = CABLE }) end
    end
  end
  add(p, { "box", at = { 1.22, H - 0.32, mid }, size = { 0.1, 0.1, len }, color = COPPER },
    { "box", at = { 1.06, H - 0.3, mid }, size = { 0.07, 0.07, len }, color = STEEL },
    { "box", at = { -1.12, H - 0.26, mid }, size = { 0.36, 0.04, len }, color = CABLE },
    { "box", at = { -1.2, H - 0.22, mid }, size = { 0.05, 0.05, len }, color = { 0.8, 0.65, 0.15 } },
    { "box", at = { -1.08, H - 0.22, mid }, size = { 0.05, 0.05, len }, color = { 0.7, 0.2, 0.15 } },
    { "box", at = { 1.44, 0.04, mid }, size = { 0.04, 0.04, len }, color = STRIP, glow = true },
    { "box", at = { -1.44, 0.04, mid }, size = { 0.04, 0.04, len }, color = STRIP, glow = true })
  return p
end

-- Small things along the walls by the door (parts, room frame): crates, bags, buckets, toolboxes, coils, bottles,
-- a wall box with its light. Which and where follows from the room's name, the same every time. They stand within
-- reach of a wall, out of the way.
function style.clutter(r, n)
  local w, d, p = r.x1 - r.x0, r.z1 - r.z0, {}
  for i = 1, n do
    local h = fk.hash("clutter", r.name, i)
    local kind, side_wall, t = h % 7, (h // 7) % 3, ((h // 21) % 1000) / 1000
    local x, z
    if side_wall == 0 then x, z = -w / 2 + 0.35, (t < 0.5 and -1 or 1) * (1.5 + (t * 2 % 1) * (d / 2 - 2.2)) -- the door's wall
    else x, z = -w / 2 + 0.9 + t * 2.2, (side_wall == 1 and -1 or 1) * (d / 2 - 0.35) end -- a side wall, near the door
    local c = THINGS[h % 5 + 1]
    if kind == 0 then add(p, { "box", at = { x, 0.22, z }, size = { 0.45, 0.44, 0.45 }, color = { 0.62, 0.66, 0.7 } },
      { "box", at = { x + 0.03, 0.56, z - 0.04 }, size = { 0.3, 0.24, 0.3 }, color = c })
    elseif kind == 1 then add(p, { "lathe", axis = "y", at = { x, 0, z }, stations = { { 0, 0.16 }, { 0.2, 0.2 }, { 0.42, 0.1 } }, sides = 8, color = { 0.56, 0.6, 0.64 } }) -- a bag
    elseif kind == 2 then add(p, { "lathe", axis = "y", at = { x, 0, z }, stations = { { 0, 0.13 }, { 0.3, 0.16 } }, sides = 10, color = c }) -- a bucket
    elseif kind == 3 then add(p, { "box", at = { x, 0.14, z }, size = { 0.5, 0.28, 0.26 }, color = { 0.72, 0.2, 0.15 } },
      { "box", at = { x, 0.3, z }, size = { 0.3, 0.04, 0.04 }, color = DARK }) -- a toolbox
    elseif kind == 4 then add(p, { "torus", at = { x, 0.05, z }, axis = "y", r = 0.2, tube = 0.045, sides = 5, segments = 12, color = CABLE }) -- a coil
    elseif kind == 5 then
      for k = 0, 2 do add(p, { "lathe", axis = "y", at = { x + k * 0.1 - 0.1, 0, z + (k % 2) * 0.08 }, stations = { { 0, 0.04 }, { 0.2, 0.04 }, { 0.3, 0.015 } }, sides = 6, color = THINGS[(h + k) % 5 + 1] }) end
    else add(p, { "box", at = { x, 1.5, z }, size = { 0.3, 0.4, 0.3 }, color = { 0.62, 0.64, 0.68 } }, -- a wall box, its lamp, its cable down
      { "box", at = { x, 1.62, z }, size = { 0.32, 0.05, 0.05 }, color = { 1, 0.7, 0.2 }, glow = true, blink = h % 2 + 1 },
      { "strut", from = { x, 1.3, z }, to = { x, 0, z }, size = { 0.03, 0.03 }, color = CABLE }) end
  end
  return p
end

-- A hangar's fittings (parts, doll frame; the door is in the middle of its near end, z1): the Makers' arches across
-- the hall, floodlight pylons down both sides, the lane's markings, and by the door what people left: a gantry,
-- crates, drums and a catwalk.
function style.hangar(r)
  local s, zn, p = r.x1 - r.x0, r.z1, {}
  local h, t = math.max(3.2, s * require("interior").HALL), math.max(0.3, s * 0.012)
  for i = 1, 7 do -- arches and pylons, sized with the hall
    local z = zn - s * i / 8
    add(p, { "box", at = { s / 2 - t / 2, h / 2, z }, size = { t, h, t * 1.6 }, color = BRONZE, mirror = true },
      { "box", at = { 0, h - t / 2, z }, size = { s, t, t * 1.6 }, color = BRONZE },
      { "strut", from = { s / 2 - t, h * 0.62, z }, to = { s / 2 - s * 0.16, h - t, z }, size = { t * 0.8, t * 0.8 }, color = BRONZE, mirror = true },
      { "strut", from = { s * 0.36, 0, z + s / 16 }, to = { s * 0.36, h * 0.45, z + s / 16 }, size = { t * 0.5, t * 0.5 }, color = DARK, mirror = true },
      { "box", at = { s * 0.36 - t * 0.5, h * 0.45, z + s / 16 }, size = { t * 1.6, t * 0.8, t * 1.2 }, color = { 0.85, 0.92, 1 }, glow = true, mirror = true })
  end
  local lane = math.min(s * 0.45, 400)
  add(p, { "box", at = { 2.2, 0.015, zn - lane / 2 }, size = { 0.15, 0.02, lane }, color = { 0.9, 0.7, 0.1 }, mirror = true })
  for i = 1, math.min(10, math.floor(lane / 6)) do -- chevrons down the lane
    add(p, { "box", at = { 0, 0.015, zn - i * 6 }, size = { 1.6, 0.02, 0.25 }, color = { 0.9, 0.7, 0.1 } })
  end
  -- by the door: a gantry over the lane, stacked crates and drums, a catwalk along the wall
  add(p, { "box", at = { 5, 3, zn - 9 }, size = { 0.3, 6, 0.3 }, color = { 0.8, 0.6, 0.15 }, mirror = true },
    { "box", at = { 0, 6.1, zn - 9 }, size = { 10.6, 0.4, 0.4 }, color = { 0.8, 0.6, 0.15 } },
    { "strut", from = { 1.5, 5.9, zn - 9 }, to = { 1.5, 4.2, zn - 9 }, size = { 0.06, 0.06 }, color = CABLE },
    { "box", at = { 1.5, 4.0, zn - 9 }, size = { 0.5, 0.4, 0.5 }, color = DARK },
    { "box", at = { 0, 0.3, zn - 9 }, size = { 0.2, 0.1, 0.2 }, color = { 1, 0.5, 0.15 }, glow = true, blink = 1 })
  for i = 0, 7 do
    local x, z = 6.5 + (i % 3) * 1.4, zn - 2.5 - (i // 3) * 1.6
    add(p, { "box", at = { x, 0.6, z }, size = { 1.2, 1.2, 1.2 }, color = ({ { 0.5, 0.42, 0.28 }, { 0.3, 0.42, 0.5 }, { 0.55, 0.3, 0.22 } })[i % 3 + 1] })
    if i % 2 == 0 then add(p, { "box", at = { x, 1.6, z }, size = { 0.9, 0.8, 0.9 }, color = { 0.72, 0.72, 0.7 } }) end
  end
  for i = 0, 4 do
    add(p, { "lathe", axis = "y", at = { -7 - (i % 2) * 0.8, 0, zn - 2.5 - (i // 2) * 0.9 }, stations = { { 0, 0.3 }, { 0.9, 0.3 } }, sides = 10, cap = true,
      color = ({ { 0.2, 0.4, 0.6 }, { 0.7, 0.25, 0.2 } })[i % 2 + 1] })
  end
  local cat = math.min(s * 0.8, 60)
  if s / 2 > 14 then
    add(p, { "box", at = { -12, 3.5, zn - cat / 2 - 1 }, size = { 1.6, 0.12, cat }, color = DARK },
      { "box", at = { -11.2, 4.5, zn - cat / 2 - 1 }, size = { 0.06, 0.06, cat }, color = STEEL })
    for z = zn - 1, zn - cat, -6 do add(p, { "box", at = { -12.7, 1.75, z }, size = { 0.15, 3.5, 0.15 }, color = DARK }) end
  end
  return p
end

-- A livery hue (0..1) as a colour.
function style.rgb(h)
  local function k(o) return math.max(0, math.min(1, math.abs(((h + o) % 1) * 6 - 3) - 1)) end
  return { k(0) * 0.75 + 0.05, k(2 / 3) * 0.75 + 0.05, k(1 / 3) * 0.75 + 0.05 }
end

-- A big bridge's fittings (dolls/cockpit.lua's frame: the eye at the origin, the floor at y0, the windows at front,
-- the hall w wide, h high and d deep behind them): the Makers' arches, one inside the other, across the hall; pale
-- inlays across the floor; the doll's livery along the walls; and people's light coves, floor strips, plants and
-- crates. Returns the parts and the lights. The three metres down the middle stay clear.
function style.bridge(w, h, d, y0, front, hue)
  local p, lights, back = {}, {}, front - d
  for z = back + 3, front - 3.5, 4.5 do
    for i, a in ipairs({ { 0.3, 0.5, 0.25 }, { 1.0, 0.3, 0.8 } }) do -- {from the wall, thickness, below the ceiling}
      local c = { BRONZE[1] * (1.15 - i * 0.2), BRONZE[2] * (1.15 - i * 0.2), BRONZE[3] * (1.15 - i * 0.2) }
      add(p, { "box", at = { w / 2 - a[1], y0 + (h - a[3]) / 2, z }, size = { a[2], h - a[3], 0.6 - i * 0.15 }, color = c, mirror = true },
        { "box", at = { 0, y0 + h - a[3], z }, size = { w - a[1] * 2, a[2], 0.6 - i * 0.15 }, color = c },
        { "strut", from = { w / 2 - a[1] - 0.1, y0 + h * 0.55, z }, to = { w / 2 - a[1] - w * 0.14, y0 + h - a[3] - 0.1, z },
          size = { a[2] * 0.7, a[2] * 0.7 }, color = c, mirror = true })
    end
  end
  for z = back + 1.2, front - 1, 2.4 do add(p, { "box", at = { 0, y0 + 0.012, z }, size = { w - 1.2, 0.02, 0.07 }, color = { 0.62, 0.64, 0.67 } }) end
  add(p, { "box", at = { w / 2 - 0.07, y0 + 1.05, front - d / 2 }, size = { 0.04, 0.2, d - 0.6 }, color = style.rgb(hue), mirror = true },
    { "box", at = { w / 2 - 0.5, y0 + 0.4, back + 1.2 }, size = { 0.8, 0.8, 0.8 }, color = { 0.62, 0.66, 0.7 }, mirror = true },
    { "box", at = { w / 2 - 0.5, y0 + 1.1, back + 1.2 }, size = { 0.6, 0.6, 0.6 }, color = { 0.3, 0.42, 0.5 } },
    { "box", at = { w / 2 - 1.5, y0 + 0.3, back + 0.9 }, size = { 0.6, 0.6, 0.6 }, color = { 0.55, 0.3, 0.22 } })
  for _, q in ipairs(add({}, plant(2.3, back + 0.8, 1.6), plant(-2.3, back + 0.8, 1.4))) do -- (plants stand on the floor: y0)
    if q.at then q.at[2] = q.at[2] + y0 else q.from[2], q.to[2] = q.from[2] + y0, q.to[2] + y0 end
    p[#p + 1] = q
  end
  add(lights, { "box", at = { w / 2 - 0.55, y0 + h - 0.12, front - d / 2 }, size = { 0.12, 0.06, d - 1.5 }, color = { 0.6, 0.7, 0.8 }, mirror = true },
    { "box", at = { 1.6, y0 + 0.03, front - d / 2 - 1 }, size = { 0.05, 0.04, d - 4 }, color = { 0.4, 0.55, 0.7 }, mirror = true })
  return p, lights
end

-- A picture: a quad for the shader to paint (kind 12 a painting, 13 a mural, 14 a sign). Its corners carry where in
-- the picture they are (the vertex colour's red and green) and a number for the shader (blue: the painting's seed or
-- the sign's pictogram / 16); v carries a hue. Corners a..d go round as seen from the front, from the bottom left.
function style.picture(mesh, a, b, c, d, kind, number, hue)
  local base = #mesh.positions // 3
  for i, pt in ipairs({ a, b, c, d }) do
    local u, v = (i == 2 or i == 3) and 1 or 0, i >= 3 and 1 or 0
    for k = 1, 3 do mesh.positions[#mesh.positions + 1] = pt[k] end
    mesh.colors[#mesh.colors + 1], mesh.colors[#mesh.colors + 2], mesh.colors[#mesh.colors + 3] = u, v, number
    mesh.uvs[#mesh.uvs + 1], mesh.uvs[#mesh.uvs + 2] = kind, hue
  end
  for _, i in ipairs({ 1, 2, 3, 1, 3, 4 }) do mesh.indices[#mesh.indices + 1] = base + i end
end

local function interior_bridge_door() return require("interior").BRIDGE.door end

-- Room r's pictures: {kind, x, y, z (the centre, room frame), width, height, wall ("door": on the corridor's side by
-- the door, facing the corridor; "back": the wall the door is in, facing the room; "side": the wall at -z, facing
-- +z), number, hue}. ctx.worlds: the hues of the worlds the Commander has landed on, the latest first.
function style.pictures(r, ctx, livery)
  local w, d = r.x1 - r.x0, r.z1 - r.z0
  local t, out = style.ROOMS[r.type], {}
  if not t then return out end
  if t.sign then out[#out + 1] = { 14, -w / 2 - 0.42, 1.55, 1.45, 0.42, 0.42, "door", t.sign / 16, livery } end
  local worlds = ctx.worlds or {}
  if r.type == "quarters" then -- paintings of the worlds landed on, over the beds' side of the room
    for i = 1, math.min(3, #worlds) do
      out[#out + 1] = { 12, -w / 2 + 0.02, 1.75, d / 2 - 1.2 - (i - 1) * 1.5, 1.2, 0.8, "back", worlds[i][1], worlds[i][2] }
    end
  elseif r.type == "concourse" then -- over the carving in its front wall: the nested arches, the Makers' own
    out[#out + 1] = { 13, interior_bridge_door(), 6.2, d / 2 - 0.03, 7, 6, "front", 0.37, 0.1 }
  elseif r.type == "galley" then -- the crew's mural of the chain: seven arches, one inside the other
    out[#out + 1] = { 13, 0, 1.5, -d / 2 + 0.02, 4.2, 2.0, "side", 0.37, livery }
  elseif r.type == "med bay" and worlds[1] then
    out[#out + 1] = { 12, -w / 2 + 0.02, 1.75, -d / 2 + 2.6, 1.2, 0.8, "back", worlds[1][1], worlds[1][2] }
  end
  return out
end

return style

-- The look of the dolls' insides (interior-style spec): human fittings in a Maker shell. Nobody built the dolls; people
-- found them and moved in. So the structure is the Makers': dark ribbed walls, and every doorway a set of nested
-- arches (the carving of CONCEPT 3.2). On top of it, bolted on, is what people brought: painted panels with the doll's
-- livery, tiles, wood and carpet, lamps, pipes and cables, shelves with their things, pictures.
-- A doll takes part when its definition has style = {livery = hue 0..1}. Presentation only: nothing here changes where
-- the Commander can walk. Surfaces are shader patterns (gbuffer.glsl, by kind): 1 floor plates, 3 ceiling panels,
-- 5 Maker shell, 6 Maker floor, 7 painted cladding, 8 carpet, 9 tiles, 10 wood, 11 grating; pictures are 12 a
-- painting, 13 a mural, 14 a sign.
local dolls = require("dolls")

local style = {}

style.CLAD = 2.2 -- metres: how high the human cladding reaches up the Makers' walls
local SHELL, SHELL_FLOOR = { 0.2, 0.185, 0.2 }, { 0.17, 0.16, 0.18 }
local BRONZE, COPPER, CABLE = { 0.36, 0.27, 0.17 }, { 0.62, 0.38, 0.22 }, { 0.12, 0.12, 0.13 }
local STEEL, DARK, WHITE, WOOD = { 0.55, 0.57, 0.6 }, { 0.22, 0.23, 0.26 }, { 0.86, 0.87, 0.88 }, { 0.48, 0.34, 0.22 }
local LEAF, POT, STRIP = { 0.26, 0.5, 0.24 }, { 0.6, 0.36, 0.26 }, { 1, 0.8, 0.5 }

-- Each room type's surfaces {kind, colour}, its height, its window {width, sill, top} in the hull-side wall, and the
-- sign by its door (the pictogram's number). A room without a wall entry shows the bare shell.
style.ROOMS = {
  galley = { floor = { 9, { 0.7, 0.66, 0.58 } }, wall = { 9, { 0.86, 0.85, 0.8 } }, ceiling = { 3, { 0.62, 0.62, 0.6 } },
    window = { 3.2, 1.05, 2.1 }, sign = 0 },
  quarters = { floor = { 8, { 0.42, 0.22, 0.2 } }, wall = { 10, { 0.6, 0.44, 0.3 } }, ceiling = { 3, { 0.6, 0.58, 0.54 } },
    height = 2.9, window = { 2.4, 0.9, 2.0 }, sign = 1 },
  bath = { floor = { 9, { 0.55, 0.68, 0.72 } }, wall = { 9, { 0.84, 0.9, 0.92 } }, ceiling = { 3, { 0.7, 0.72, 0.74 } },
    height = 2.9, window = { 1.4, 1.7, 2.2 }, sign = 2 },
  ["med bay"] = { floor = { 1, { 0.62, 0.66, 0.68 } }, wall = { 7, { 0.88, 0.9, 0.9 } }, ceiling = { 3, { 0.72, 0.74, 0.76 } },
    window = { 2.0, 1.2, 2.1 }, sign = 3 },
  ["engine room"] = { floor = { 11, { 0.42, 0.42, 0.45 } }, height = 4.6, sign = 4 },
  ["cargo deck"] = { floor = { 1, { 0.3, 0.31, 0.34 } }, height = 4.2, sign = 5 },
  ["suit bay"] = { floor = { 1, { 0.34, 0.35, 0.38 } }, wall = { 7, { 0.66, 0.67, 0.7 } }, sign = 6 },
}

-- The style of a doll kind (its definition's), or nil: the plain look.
function style.of(kind) return kind and dolls.by_id[kind] and dolls.by_id[kind].style or nil end

-- Room r's surfaces under style st: floor, wall (the cladding; nil: bare shell), ceiling, shell (each {kind, colour}).
function style.surfaces(r)
  local t = style.ROOMS[r.type] or {}
  if r.name == "corridor" or r.name == "doorway" or r.name == "passage" then
    return { 6, SHELL_FLOOR }, { 7, { 0.56, 0.54, 0.5 } }, { 5, SHELL }, { 5, SHELL }
  end
  return t.floor or { 6, SHELL_FLOOR }, t.wall, t.ceiling or { 5, SHELL }, { 5, SHELL }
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
  local p = doorway(w, shut)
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
      if i % 3 == 0 then add(p, { "box", at = { x, 1.4, z }, size = { 0.8, 0.8, 0.8 }, color = { 0.55, 0.5, 0.42 } }) end
    end
    add(p, { "box", at = { -0.7, 0.015, 0 }, size = { 0.1, 0.02, d - 1.5 }, color = { 0.9, 0.7, 0.1 } }, -- the lane's edges
      { "box", at = { 0.7, 0.015, 0 }, size = { 0.1, 0.02, d - 1.5 }, color = { 0.9, 0.7, 0.1 } })
  elseif t == "suit bay" then
    add(p, { "box", at = { -far + 0.3, 1.0, d / 2 - 1.2 }, size = { 0.5, 2.0, 1.6 }, color = { 0.4, 0.42, 0.46 } }, -- lockers
      { "box", at = { -far + 0.56, 1.5, d / 2 - 1.6 }, size = { 0.02, 0.1, 0.3 }, color = WHITE },
      { "box", at = { -far + 0.56, 1.5, d / 2 - 0.8 }, size = { 0.02, 0.1, 0.3 }, color = WHITE },
      { "box", at = { -far + 0.4, 0.25, -d / 2 + 1.2 }, size = { 0.6, 0.5, 1.4 }, color = WOOD }) -- a bench
  end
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
  add(p, { "box", at = { 1.22, H - 0.32, mid }, size = { 0.1, 0.1, len }, color = COPPER },
    { "box", at = { 1.06, H - 0.3, mid }, size = { 0.07, 0.07, len }, color = STEEL },
    { "box", at = { -1.12, H - 0.26, mid }, size = { 0.36, 0.04, len }, color = CABLE },
    { "box", at = { -1.2, H - 0.22, mid }, size = { 0.05, 0.05, len }, color = { 0.8, 0.65, 0.15 } },
    { "box", at = { -1.08, H - 0.22, mid }, size = { 0.05, 0.05, len }, color = { 0.7, 0.2, 0.15 } },
    { "box", at = { 1.44, 0.04, mid }, size = { 0.04, 0.04, len }, color = STRIP, glow = true },
    { "box", at = { -1.44, 0.04, mid }, size = { 0.04, 0.04, len }, color = STRIP, glow = true })
  return p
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
  elseif r.type == "galley" then -- the crew's mural of the chain: seven arches, one inside the other
    out[#out + 1] = { 13, 0, 1.5, -d / 2 + 0.02, 4.2, 2.0, "side", 0.37, livery }
  elseif r.type == "med bay" and worlds[1] then
    out[#out + 1] = { 12, -w / 2 + 0.02, 1.75, -d / 2 + 2.6, 1.2, 0.8, "back", worlds[1][1], worlds[1][2] }
  end
  return out
end

return style

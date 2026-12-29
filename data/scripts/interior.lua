-- Interiors (vessel-interiors spec): every doll's inside, made for people, where the Commander walks as a human.
-- A layout per doll kind, the same every time: a corridor spine with the bridge at its front (the doll's controls),
-- side rooms along it (quarters, a drone bay, the cargo deck, the suit bay where the Exosuit goes on, the clone bay),
-- and behind it a
-- hangar for each kind of doll the hold carries, with that doll docked at full scale and a ramp up into it.
-- Coordinates: the doll's own frame, metres, floor at y = 0, +z towards the bridge. The free space is a list of
-- rectangles the Commander's centre may be in (walls already set back by the body's radius; neighbours overlap where
-- they connect); a door is such a rectangle too, free only while it is open.
local dolls = require("dolls")

local interior = {}

interior.HEIGHT = 3.2 -- metres from floor to ceiling
interior.BRIDGE = { name = "the carving", door = -12, width = 26, depth = 30, height = 14 } -- Harbour's hidden bridge (M19)
interior.EYE = 1.65   -- the Commander's eye above the floor
interior.REACH = 1.8  -- metres: what the Commander can use
interior.RADIUS = 0.3 -- the body's radius: walls stand this far beyond the free space

local ROOM = { w = 9, d = 9 } -- side rooms (a biotope takes three slots and is wider)
local layouts = {}

local function rect(t, x0, z0, x1, z1, name, door)
  t[#t + 1] = { x0 = math.min(x0, x1), z0 = math.min(z0, z1), x1 = math.max(x0, x1), z1 = math.max(z0, z1), name = name,
    door = door }
  return t[#t]
end

-- The rooms a doll kind has, in order along its corridor: {name, type, slots, width}. Everything a crew needs (a
-- galley, quarters, a bath, a med bay, the engine room to keep it running, a cargo deck) in every doll but the Exosuit;
-- more quarters the bigger it is; a workshop, a lab, life support and a drone bay from a kilometre up; a biotope where
-- food grows from six kilometres up.
function interior.plan(kind)
  local def = dolls.by_id[kind]
  local out = {}
  local function room(t, name, slots, width) out[#out + 1] = { name = name or t, type = t, slots = slots or 1, width = width or ROOM.w } end
  if def.carries.exosuit then room("suit bay") end
  if kind == "jump_ship" then room("clone bay") end
  if def.concourse then -- Harbour's main deck: what a Commander between contracts needs, and the lift to the rest
    room("galley") room("quarters") room("bath") room("med bay") room("engine room") room("life support") room("cargo deck")
    room("biotope", nil, 3, 30) room("lift") -- (a garden, as in every doll this size)
    return out
  end
  if kind ~= "exosuit" then
    room("galley")
    local n = 1 + math.floor(math.log(def.size_m / 72, 10) * 1.5)
    for q = 1, math.max(1, n) do room("quarters", n > 1 and ("quarters " .. q) or "quarters") end
    room("bath") room("med bay") room("engine room")
    if def.size_m >= 1000 then room("workshop") room("lab") room("life support") room("drone bay") end
  end
  room("cargo deck") -- (what boarding parties are after: thieves.lua)
  if def.size_m >= 6000 then room("biotope", nil, 3, 30) end
  if interior.decks(kind) > 1 then room("lift") end -- (by the bridge: up and down to the other decks)
  return out
end

interior.DECK = 5 -- metres from one deck's floor to the next one's (decks below the main deck)

-- How many decks a doll kind has: the main deck (the bridge, the hangars, a crew's rooms) and, in dolls from about
-- 1.4 km up, decks below it, more the bigger the doll (the Jump Ship has 17). Lifts join them.
function interior.decks(kind)
  local size = dolls.by_id[kind].size_m
  if size < 1400 then return 1 end
  return math.floor(1 + math.log(size / 1000, 10) * 7)
end

-- The themes of the decks below the main deck: what their rooms are ({type, count, slots, width}).
interior.THEMES = {
  { "habitation", { { "quarters", 6 }, { "galley", 1 }, { "bath", 2 }, { "med bay", 1 } } },
  { "engineering", { { "engine room", 2 }, { "life support", 2 }, { "workshop", 2 }, { "drone bay", 1 } } },
  { "cargo", { { "cargo deck", 6 }, { "drone bay", 1 } } },
  { "research", { { "lab", 4 }, { "workshop", 1 }, { "med bay", 1 } } },
  { "agriculture", { { "biotope", 2, 3, 30 }, { "galley", 1 }, { "cargo deck", 1 } } },
}

-- The places a crew lives in (crews spec, design §6b), after the rooms of the doll's second deck: {type, count, slots,
-- width}. (The Walker's crew make do with its galley; the Jump Ship's districts have their own: jump_ship_interior.)
interior.PLACES = {
  land_explorer = { { "mess", 1 }, { "lounge", 1 }, { "gym", 1 } },
  drop_ship = { { "mess", 1 }, { "bar", 1 }, { "gym", 1 }, { "rec room", 1 } },
  continental_explorer = { { "mess", 2 }, { "bar", 1 }, { "gym", 1 }, { "court", 1, 2, 20 }, { "library", 1 }, { "quiet room", 1 } },
  space_station = { { "mess", 3 }, { "café", 1 }, { "restaurant", 1 }, { "bar", 2 }, { "court", 1, 2, 20 }, { "pool", 1, 2, 20 },
    { "gym", 1 }, { "park", 1, 3, 30 }, { "cinema", 1, 2, 12 }, { "school", 1 }, { "playground", 1, 2, 16 }, { "clinic", 1 },
    { "market", 1, 2, 16 } },
}

-- Appends rooms {type, count, slots, width} to a deck plan.
function interior.add_rooms(out, list)
  for _, entry in ipairs(list) do
    for i = 1, entry[2] do
      out[#out + 1] = { name = entry[2] > 1 and (entry[1] .. " " .. i) or entry[1], type = entry[1], slots = entry[3] or 1,
        width = entry[4] or ROOM.w }
    end
  end
  return out
end

-- Deck n's rooms (n >= 2) in a doll kind, the same in every game (a class of doll is built the same: a hash of the
-- kind and deck, not the world's seed): a lift, then the rooms of a theme (agriculture only in dolls big enough for
-- biotopes). Returns the plan and the theme's name.
function interior.deck_plan(kind, n)
  local themes = {}
  for _, t in ipairs(interior.THEMES) do
    if t[1] ~= "agriculture" or dolls.by_id[kind].size_m >= 6000 then themes[#themes + 1] = t end
  end
  local theme = themes[fk.hash("decks", kind, n) % #themes + 1]
  local out = interior.add_rooms({ { name = "lift", type = "lift", slots = 1, width = ROOM.w } }, theme[2])
  if n == 2 then interior.add_rooms(out, interior.PLACES[kind] or {}) end
  return out, theme[1]
end

-- The corridor and its side rooms for a plan: each room on the side filled less far, right first, through its door.
-- Returns free, doors, fixtures, rooms (the corridor first) and the corridor's length.
local function corridor_rooms(plan, catalog)
  local free, doors, fixtures, rooms = {}, {}, {}, {}
  local cursor = { [1] = 0, [-1] = 0 } -- how far along the corridor each side is filled
  local placed = {}
  for _, r in ipairs(plan) do
    local side = cursor[1] <= cursor[-1] and 1 or -1
    local depth = r.slots * 12 - 3
    placed[#placed + 1] = { r = r, side = side, zc = cursor[side] + 1.5 + depth / 2, depth = depth }
    cursor[side] = cursor[side] + depth + 3
  end
  local spine = math.max(cursor[1], cursor[-1]) + 6
  rect(free, -1.2, 0, 1.2, spine) -- the corridor
  local corridor = { name = "corridor", x0 = -1.5, z0 = 0, x1 = 1.5, z1 = spine, open = { x0 = {}, x1 = {}, z1 = { { -1.5, 1.5 } } },
    roofless = false }
  rooms[#rooms + 1] = corridor
  for _, pl in ipairs(placed) do -- side rooms through their doors
    local r, side, zc, depth = pl.r, pl.side, pl.zc, pl.depth
    local name = r.name
    local inner, outer = side * 1.9, side * (1.9 + r.width)
    rect(free, inner + side * 0.1, zc - depth / 2 + 0.3, outer - side * 0.3, zc + depth / 2 - 0.3, name)
    doors[#doors + 1] = rect({}, side * 1.0, zc - 0.5, side * 2.2, zc + 0.5, name, true)
    rooms[#rooms + 1] = { name = name, type = r.type, x0 = math.min(inner, outer), z0 = zc - depth / 2, x1 = math.max(inner, outer),
      z1 = zc + depth / 2, door = { x = side * 1.7, z = zc, side = side }, side = side,
      height = catalog[r.type] and catalog[r.type].height,
      open = { [side > 0 and "x0" or "x1"] = { { zc - 0.6, zc + 0.6, door = name } } } }
    local wall = side > 0 and corridor.open.x1 or corridor.open.x0 -- the corridor's own doorway there
    wall[#wall + 1] = { zc - 0.6, zc + 0.6 }
    rooms[#rooms + 1] = { name = "doorway", x0 = math.min(side * 1.5, side * 1.9), z0 = zc - 0.6, x1 = math.max(side * 1.5, side * 1.9),
      z1 = zc + 0.6, open = { x0 = { { zc - 0.6, zc + 0.6 } }, x1 = { { zc - 0.6, zc + 0.6 } } }, low = true }
    local t = catalog[r.type]
    if r.type == "lift" then -- two lift cars against the far wall: up (nearer the corridor's start) and down
      fixtures[#fixtures + 1] = { "lift", side * (1.9 + r.width - 1.6), zc - 2, dir = -1, room = name }
      fixtures[#fixtures + 1] = { "lift", side * (1.9 + r.width - 1.6), zc + 2, dir = 1, room = name }
    elseif t and t.fixture then -- where the room's use is: by its far wall, across from the door
      fixtures[#fixtures + 1] = { t.fixture, side * (1.9 + r.width / 2), zc, room = name }
    end
  end
  return free, doors, fixtures, rooms, spine, corridor
end
interior.corridor_rooms = corridor_rooms -- (hull-true layouts build their districts with it)

-- The furniture people bump into (layout.solid), from the rooms' catalog parts.
local function furnish(layout, catalog)
  layout.solid = {}
  for _, r in ipairs(layout.rooms) do
    local t = r.type and catalog[r.type]
    if t then
      local cx, cz, side = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.side or 1
      for _, f in ipairs(interior.footprints(t.parts(r.x1 - r.x0, r.z1 - r.z0))) do
        rect(layout.solid, cx + side * f[1], cz + f[3], cx + side * f[2], cz + f[4])
      end
    end
  end
  return layout
end
interior.furnish = furnish

-- Fixture name in doll kind, on whichever deck it is (a hull-true layout's decks: its main deck's decks list):
-- f, deck (nil: the main deck), or nil.
function interior.find(kind, name, of)
  for _, n in ipairs(interior.layout(kind).decks or { 1 }) do
    for _, f in ipairs(interior.deck(kind, n).fixtures) do
      if f[1] == name and (not of or f.kind == of) then return f, n > 1 and n or nil end
    end
  end
end

-- Deck n of a doll kind (1: the main deck, interior.layout). Lower decks are a corridor of rooms from their plan with
-- the lift at its start, closed at both ends: {free, doors, fixtures, rooms, spawn (by the lift), length, theme}.
function interior.deck(kind, n)
  if not n or n <= 1 then return interior.layout(kind) end
  local key = kind .. "#" .. n
  if layouts[key] then return layouts[key] end
  local own = dolls.by_id[kind].interior
  if own then layouts[key] = (type(own) == "table" and own or require(own)).deck(n) return layouts[key] end
  local catalog = require("interior.rooms").types
  local plan, theme = interior.deck_plan(kind, n)
  local free, doors, fixtures, rooms, spine, corridor = corridor_rooms(plan, catalog)
  corridor.open.z1 = nil -- (a dead end: no bridge down here)
  local layout = furnish({ free = free, doors = doors, fixtures = fixtures, rooms = rooms, spawn = { 0, 2 }, length = spine,
    theme = theme, deck = n, kind = kind }, catalog)
  layouts[key] = layout
  return layout
end

-- A doll whose definition names an interior module (def.interior: its name or the module) has a hull-true layout: the module's deck(n) gives
-- each deck in the doll's own frame (metres, as its hull is built), with hull_true = true and level, the deck's floor
-- height (chain.interior_frame).
-- The layout of a doll kind: {free = {rects}, doors = {rects}, fixtures = {{kind, x, z, ...}}, rooms = {{name, x0,
-- z0, x1, z1, type}}, spawn = {x, z}}. Fixtures: seat (the controls), ramp (into a docked doll of kind), exit (out of a
-- docked doll), tram (a stop of the tram along the hangars: from the corridor to each hangar's ramp in turn and back),
-- and each room's own (interior/rooms.lua: suit, clone, eat, sleep, heal, maintain, workbench, lab, harvest).
-- How a doll stands docked in a hangar: its definition's dock, or for one without (a mod's) on the floor by its size.
function interior.dock(kind)
  local def = dolls.by_id[kind]
  return def.dock or { rise = 0, z = 0, under = def.size_m * 0.3, gate = def.size_m * 0.3 + 3 }
end

function interior.layout(kind)
  if layouts[kind] then return layouts[kind] end
  local def = dolls.by_id[kind]
  if def.interior then -- (a hull-true layout of its own: a module's name, or the module)
    layouts[kind] = (type(def.interior) == "table" and def.interior or require(def.interior)).deck(1)
    return layouts[kind]
  end -- (a hull-true layout of its own)
  local catalog = require("interior.rooms").types
  local free, doors, fixtures, rooms, spine, corridor = corridor_rooms(interior.plan(kind), catalog)
  -- the bridge at the front: the doll's cockpit (dolls/cockpit.lua draws it), its back open to the corridor; the seat
  -- where cockpit.EYE sits over the floor, so the cabin seen from the seat and walked into are the same place
  local c = def.cockpit or { width = 6, depth = 6 }
  local front = math.max(c.depth * 0.35, 3.6)
  local seat_z = spine + c.depth - front
  local hall = def.concourse -- (Harbour: a concourse at the front instead of a bridge, and no seat to take)
  if hall then
    seat_z, front = spine + hall.depth / 2, hall.depth / 2
    rect(free, -hall.width / 2 + 0.3, spine - 0.5, hall.width / 2 - 0.3, spine + hall.depth - 0.3)
    local z1, bridge = spine + hall.depth, interior.BRIDGE
    rooms[#rooms + 1] = { name = "concourse", type = "concourse", x0 = -hall.width / 2, z0 = spine, x1 = hall.width / 2,
      z1 = z1, height = hall.height, open = { z0 = { { -1.5, 1.5 } }, z1 = { { bridge.door - 1, bridge.door + 1, door = bridge.name } } } }
    fixtures[#fixtures + 1] = { "board", 0, spine + hall.depth - 3.4 } -- (the mission board, in front of its desk: contracts.lua)
    fixtures[#fixtures + 1] = { "yard", hall.width / 2 - 3.2, spine + hall.depth - 9 } -- (the yard's desk, at the stall to its right: yard.lua)
    -- the Makers' bridge, behind the carving (story/ending.lua: sealed until the search is over)
    local bx = bridge.door
    rect(doors, bx - 0.9, z1 - 0.8, bx + 0.9, z1 + 0.9, bridge.name, true)
    rect(free, bx - bridge.width / 2 + 0.3, z1 + 0.6, bx + bridge.width / 2 - 0.3, z1 + bridge.depth - 0.3, bridge.name)
    rooms[#rooms + 1] = { name = bridge.name, type = "makers bridge", x0 = bx - bridge.width / 2, z0 = z1, x1 = bx + bridge.width / 2,
      z1 = z1 + bridge.depth, height = bridge.height, door = { x = bx, z = z1 - 0.5, side = 1 },
      open = { z0 = { { bx - 1, bx + 1, door = bridge.name } } } }
    fixtures[#fixtures + 1] = { "throne", bx, z1 + bridge.depth / 2 - 6.8 } -- (at the foot of the dais, before the seat)
  else
    rect(free, -c.width / 2 + 0.3, spine - 0.5, c.width / 2 - 0.3, seat_z + front - 1.9)
    fixtures[#fixtures + 1] = { "seat", 1.2, seat_z - 0.5 } -- beside the seat
  end
  local kinds = {}
  for k in pairs(def.carries) do
    if k ~= "exosuit" then kinds[#kinds + 1] = k end
  end
  table.sort(kinds, function(a, b) return dolls.by_id[a].size_m < dolls.by_id[b].size_m end) -- the nearest smallest
  local z = 0
  for _, k in ipairs(kinds) do -- hangars behind the corridor, each as big as its docked doll
    local s = math.max(30, dolls.by_id[k].size_m * 1.3)
    rect(free, -1.2, z - 3.5, 1.2, z + 0.5) -- the hangar door's passage
    rect(free, -s / 2 + 0.3, z - 3 - s + 0.3, s / 2 - 0.3, z - 3.3, "hangar " .. k)
    rooms[#rooms + 1] = { name = "passage", x0 = -1.5, z0 = z - 3, x1 = 1.5, z1 = z, open = { z0 = { { -1.5, 1.5 } },
      z1 = { { -1.5, 1.5 } } } }
    rooms[#rooms + 1] = { name = "hangar " .. k, x0 = -s / 2, z0 = z - 3 - s, x1 = s / 2, z1 = z - 3, docked = k,
      open = { z1 = { { -1.5, 1.5 } } } }
    if z == 0 then corridor.open.z0 = { { -1.5, 1.5 } } end
    local near = z - 3 - s / 2 + interior.dock(k).z -- under the docked doll's door (it stands in the hall's middle)
    fixtures[#fixtures + 1] = { "ramp", 0, near, kind = k, gate = interior.dock(k).gate } -- (its boarding lift)
    fixtures[#fixtures + 1] = { "tram", -4, near, stop = dolls.by_id[k].name .. " hangar" } -- (out of the ramp's reach)
    z = z - 3 - s
  end
  if #kinds > 0 then table.insert(fixtures, #fixtures - #kinds * 2 + 1, { "tram", 0, 0.4, stop = "corridor" }) end
  fixtures[#fixtures + 1] = { "exit", 0, 1 } -- (only in a docked doll: down its ramp into the parent's hangar)
  local layout = furnish({ free = free, doors = doors, fixtures = fixtures, rooms = rooms, spawn = { 0, 2 },
    seat = { 0, seat_z }, length = seat_z + front - z, deck = 1, kind = kind,
    concourse = hall and { 0, spine + hall.depth * 0.4 } or nil }, catalog)
  layouts[kind] = layout
  return layout
end

local function inside(r, x, z) return x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 end

-- The floor footprints of furniture parts (room frame): {x0, x1, z0, z1} for each part that stands on the floor and
-- reaches above the knees (boxes, tapers, upright lathes and struts; mirrored parts twice), grown by the body's radius.
function interior.footprints(parts)
  local out = {}
  local function add(x0, x1, z0, z1, bottom, top, mirror)
    if bottom > 0.5 or top < 0.4 then return end -- (over the head, or something to step over)
    local R = interior.RADIUS
    out[#out + 1] = { x0 - R, x1 + R, z0 - R, z1 + R }
    if mirror then out[#out + 1] = { -x1 - R, -x0 + R, z0 - R, z1 + R } end
  end
  for _, p in ipairs(parts) do
    local kind = p[1]
    if (kind == "box" or kind == "taper") and p.at and p.size then
      local a, sz = p.at, p.size
      add(a[1] - sz[1] / 2, a[1] + sz[1] / 2, a[3] - sz[3] / 2, a[3] + sz[3] / 2, a[2] - sz[2] / 2, a[2] + sz[2] / 2, p.mirror)
    elseif kind == "lathe" and p.axis == "y" then
      local r, top = 0, p.at[2]
      for _, st in ipairs(p.stations) do r, top = math.max(r, st[2]), math.max(top, p.at[2] + st[1]) end
      add(p.at[1] - r, p.at[1] + r, p.at[3] - r, p.at[3] + r, p.at[2], top, p.mirror)
    elseif kind == "strut" and p.from[1] == p.to[1] and p.from[3] == p.to[3] then -- (upright: posts and trunks)
      local h = p.size[1] / 2
      add(p.from[1] - h, p.from[1] + h, p.from[3] - h, p.from[3] + h, math.min(p.from[2], p.to[2]), math.max(p.from[2], p.to[2]), p.mirror)
    end
  end
  return out
end

-- Is (x, z) free in the layout, with the doors open as open(name) says? Furniture (layout.solid) is not.
function interior.free(layout, x, z, open)
  for _, r in ipairs(layout.solid or {}) do
    if inside(r, x, z) then return false end
  end
  for _, r in ipairs(layout.free) do
    if inside(r, x, z) then return true end
  end
  for _, d in ipairs(layout.doors) do
    if open(d.name) and inside(d, x, z) then return true end
  end
  return false
end

-- Moves walker w ({x, z}) by (dx, dz) in the layout, sliding along walls: each axis on its own when the whole step
-- would leave the free space.
function interior.move(layout, w, dx, dz, open)
  if interior.free(layout, w.x + dx, w.z + dz, open) then w.x, w.z = w.x + dx, w.z + dz return end
  if interior.free(layout, w.x + dx, w.z, open) then w.x = w.x + dx end
  if interior.free(layout, w.x, w.z + dz, open) then w.z = w.z + dz end
end

-- The tram stop after stop f on its line (fixtures in order, wrapping round).
function interior.next_stop(layout, f)
  local stops, at = interior.line_stops(layout, f)
  return stops[at % #stops + 1]
end

-- The stops of tram stop f's line in order, and f's place among them.
function interior.line_stops(layout, f)
  local stops, at = {}, 1
  for _, s in ipairs(layout.fixtures) do
    if s[1] == "tram" and s.line == f.line then
      stops[#stops + 1] = s
      if s == f then at = #stops end
    end
  end
  return stops, at
end

-- The fixture or door within reach of (x, z), the nearest: {kind, ...} or {"door", name = ...}, or nil.
function interior.near(layout, x, z, docked)
  local best, found = interior.REACH * interior.REACH, nil
  local function try(f, fx, fz)
    local d = (fx - x) * (fx - x) + (fz - z) * (fz - z)
    if d <= best then best, found = d, f end
  end
  for _, f in ipairs(layout.fixtures) do
    if f[1] ~= "exit" or docked then try(f, f[2], f[3]) end
  end
  for _, r in ipairs(layout.rooms) do
    if r.door then try({ "door", r.door.x, r.door.z, name = r.name }, r.door.x, r.door.z) end
  end
  return found
end

-- How high room r is: hangars as tall as what they hold, doorways to their lintel, a styled room as its type says.
interior.HALL = 0.66 -- a hangar's height, of its width
function interior.room_height(r, st)
  if r.low then return 2.4 end
  local h = r.docked and math.max(interior.HEIGHT, (r.x1 - r.x0) * interior.HALL) or interior.HEIGHT
  return st and require("interior.style").height(r) or r.height or h
end

-- What the Commander has found, for the rooms that show it (interior/style.lua): {rev (changes when the rest does),
-- worlds = {{seed 0..1, hue 0..1}, ...}, artifacts}. Presentation sets it (main.lua).
function interior.context() return { rev = 0, worlds = {}, artifacts = 0 } end

-- The walls, floor and ceiling of room r into mesh (presentation): each wall with its openings (doorways with a lintel;
-- joins between rooms as tall as the smaller room), and a door panel in each shut doorway (closed(name)).
-- Each vertex's u tells the shader the surface (gbuffer.glsl: 1 floor, 2 wall, 3 ceiling, 4 furniture).
local function walls(mesh, r, closed, st)
  local style = require("interior.style")
  local hue = st and st.livery or 0
  if st and r.docked then hue = math.max(1, (r.x1 - r.x0) / 90) end -- (a hangar: its cladding's scale, for the shader)
  local function quad(a, b, c, d, color, kind)
    local base = #mesh.positions // 3
    for _, p in ipairs({ a, b, c, d }) do
      for k = 1, 3 do mesh.positions[#mesh.positions + 1], mesh.colors[#mesh.colors + 1] = p[k], color[k] end
      mesh.uvs[#mesh.uvs + 1], mesh.uvs[#mesh.uvs + 2] = kind or 2, hue
    end
    for _, i in ipairs({ 1, 2, 3, 1, 3, 4 }) do mesh.indices[#mesh.indices + 1] = base + i end
  end
  local H, LINTEL = interior.HEIGHT, 2.4
  local floor, wall, ceiling, door = { 0.32, 0.33, 0.36 }, { 0.62, 0.64, 0.68 }, { 0.5, 0.52, 0.56 }, { 0.85, 0.55, 0.2 }
  if r.type == "biotope" then floor, wall, ceiling = { 0.36, 0.3, 0.22 }, { 0.55, 0.62, 0.58 }, { 0.8, 0.85, 0.9 } end
  if r.type == "bath" then floor, wall = { 0.75, 0.78, 0.8 }, { 0.82, 0.86, 0.88 } end
  -- one wall: along u from a to b at fixed v; facing tells which way it faces (into the room)
  local function panel(axis, v, u0, u1, y0, y1, facing, color, kind)
    if u1 - u0 < 1e-6 then return end
    if axis == "x" then -- a wall at x = v, spanning z
      if facing > 0 then quad({ v, y0, u1 }, { v, y0, u0 }, { v, y1, u0 }, { v, y1, u1 }, color, kind)
      else quad({ v, y0, u0 }, { v, y0, u1 }, { v, y1, u1 }, { v, y1, u0 }, color, kind) end
    else -- a wall at z = v, spanning x
      if facing > 0 then quad({ u0, y0, v }, { u1, y0, v }, { u1, y1, v }, { u0, y1, v }, color, kind)
      else quad({ u1, y0, v }, { u0, y0, v }, { u0, y1, v }, { u1, y1, v }, color, kind) end
    end
  end
  local h = interior.room_height(r, st)
  local fl, clad, ce, shell = { 1, floor }, nil, { 3, ceiling }, { 2, wall }
  if st then fl, clad, ce, shell = style.surfaces(r) end -- (interior/style.lua: a Maker shell, people's cladding on it)
  local glass = r.glass or {}
  local FRAME = { 0.78, 0.8, 0.84 } -- (window frames and mullions)
  if r.round then -- a round hall: a floor disc, a ring of glass between a sill and a lintel, ribs up to a glass dome
    local cx, cz, R, n = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.round, 48
    local apex = h + R * 0.35
    local function open(a) -- (r.gap = {a0, a1}: an arc open into a room beyond, no sill or mullions)
      return r.gap and a > r.gap[1] - 1e-9 and a < r.gap[2] + 1e-9
    end
    for i = 0, n - 1 do
      local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
      local p0, p1 = { cx + R * math.cos(a0), cz + R * math.sin(a0) }, { cx + R * math.cos(a1), cz + R * math.sin(a1) }
      quad({ cx, 0, cz }, { p1[1], 0, p1[2] }, { p0[1], 0, p0[2] }, { p0[1], 0, p0[2] }, fl[2], fl[1])
      local gap = open((a0 + a1) / 2)
      if not gap then quad({ p0[1], 0, p0[2] }, { p1[1], 0, p1[2] }, { p1[1], 0.9, p1[2] }, { p0[1], 0.9, p0[2] }, shell[2], shell[1]) end -- (the sill)
      quad({ p0[1], h - 1.5, p0[2] }, { p1[1], h - 1.5, p1[2] }, { p1[1], h, p1[2] }, { p0[1], h, p0[2] }, FRAME, 2) -- (the lintel)
      local t0 = { -math.sin(a0) * 0.45, math.cos(a0) * 0.45 } -- (frames thick enough to see across the hall)
      if not (gap and open(a0)) then
        quad({ p0[1] - t0[1], 0.9, p0[2] - t0[2] }, { p0[1] + t0[1], 0.9, p0[2] + t0[2] }, { p0[1] + t0[1], h - 1.5, p0[2] + t0[2] },
          { p0[1] - t0[1], h - 1.5, p0[2] - t0[2] }, FRAME, 2) -- (a mullion)
      end
      if r.glints and not gap then -- a thin glint across each pane, just inside the glass, so the glass reads
        local k, c0 = 0.04, { 0.93, 0.96, 1 }
        local q0 = { p0[1] + (cx - p0[1]) / R * 0.3, p0[2] + (cz - p0[2]) / R * 0.3 }
        local q1 = { p1[1] + (cx - p1[1]) / R * 0.3, p1[2] + (cz - p1[2]) / R * 0.3 }
        local y0, y1 = 1.4, h - 2.2
        quad({ q0[1] + (q1[1] - q0[1]) * 0.2, y0, q0[2] + (q1[2] - q0[2]) * 0.2 }, { q0[1] + (q1[1] - q0[1]) * (0.2 + k), y0, q0[2] + (q1[2] - q0[2]) * (0.2 + k) },
          { q0[1] + (q1[1] - q0[1]) * (0.75 + k), y1, q0[2] + (q1[2] - q0[2]) * (0.75 + k) }, { q0[1] + (q1[1] - q0[1]) * 0.75, y1, q0[2] + (q1[2] - q0[2]) * 0.75 }, c0, 2)
      end
      if i % 4 == 0 then -- a rib of the dome, from the lintel to the apex
        quad({ p0[1] - t0[1] * 2, h, p0[2] - t0[2] * 2 }, { p0[1] + t0[1] * 2, h, p0[2] + t0[2] * 2 }, { cx + t0[1] * 0.5, apex, cz + t0[2] * 0.5 },
          { cx - t0[1] * 0.5, apex, cz - t0[2] * 0.5 }, FRAME, 2)
      end
    end
    return
  end
  -- a glass floor or ceiling: its frame and a grid of mullions every 6 m, open between them
  local function grid(y, color, kind)
    local m, W = 0.15, 6
    local function strip(x0, z0, x1, z1) quad({ x0, y, z0 }, { x1, y, z0 }, { x1, y, z1 }, { x0, y, z1 }, color, kind) end
    strip(r.x0, r.z0, r.x1, r.z0 + 0.6) strip(r.x0, r.z1 - 0.6, r.x1, r.z1)
    strip(r.x0, r.z0, r.x0 + 0.6, r.z1) strip(r.x1 - 0.6, r.z0, r.x1, r.z1)
    for x = r.x0 + W, r.x1 - W / 2, W do strip(x - m, r.z0, x + m, r.z1) end
    for z = r.z0 + W, r.z1 - W / 2, W do strip(r.x0, z - m, r.x1, z + m) end
  end
  if not r.wall_only then
    -- (a glass floor's frames 2 cm down: never in the plane of a floor it meets)
    if glass.floor then grid(-0.02, FRAME, fl[1]) else quad({ r.x0, 0, r.z0 }, { r.x1, 0, r.z0 }, { r.x1, 0, r.z1 }, { r.x0, 0, r.z1 }, fl[2], fl[1]) end
    if glass.ceiling then grid(h, FRAME, ce[1]) else quad({ r.x0, h, r.z1 }, { r.x1, h, r.z1 }, { r.x1, h, r.z0 }, { r.x0, h, r.z0 }, ce[2], ce[1]) end
  end
  -- a stretch of wall from y0 to y1: the shell, with the cladding on its lower part where the room has one
  local function stretch(axis, v, u0, u1, y0, y1, facing)
    local split = clad and math.min(style.CLAD, h) or y0
    if clad and y0 < split then panel(axis, v, u0, u1, y0, math.min(y1, split), facing, clad[2], clad[1]) end
    if y1 > split then panel(axis, v, u0, u1, math.max(y0, split), y1, facing, shell[2], shell[1]) end
  end
  local window = st and style.window(r)
  for _, name in ipairs({ "x0", "x1", "z0", "z1" }) do -- (in a fixed order: the same mesh every time)
    local w = ({ x0 = { "x", r.x0, r.z0, r.z1 }, x1 = { "x", r.x1, r.z0, r.z1 }, z0 = { "z", r.z0, r.x0, r.x1, 1 },
      z1 = { "z", r.z1, r.x0, r.x1, -1 } })[name]
    if not (r.wall_only and r.wall_only ~= name) then
      local axis, v, u0, u1 = w[1], w[2], w[3], w[4]
      local facing = axis == "x" and (name == "x0" and 1 or -1) or w[5]
      local gaps = {}
      for _, g in ipairs(r.open and r.open[name] or {}) do gaps[#gaps + 1] = g end
      if window and window[1] == name then gaps[#gaps + 1] = { window[2], window[3], sill = window[4], top = window[5] } end
      table.sort(gaps, function(p, q) return p[1] < q[1] end)
      if glass[name] then -- a glass wall: windows from a sill to a lintel wherever the wall has no opening, mullions every 4 m
        local panes, at = {}, u0
        for _, g in ipairs(gaps) do
          if g[1] - at > 1 then panes[#panes + 1] = { at + 0.3, g[1] - 0.3, sill = 0.9, top = h - 0.5 } end
          panes[#panes + 1], at = g, math.max(at, g[2])
        end
        if u1 - at > 1 then panes[#panes + 1] = { at + 0.3, u1 - 0.3, sill = 0.9, top = h - 0.5 } end
        gaps = panes
        for _, g in ipairs(gaps) do
          if g.sill == 0.9 then
            for u = g[1] + 4, g[2] - 2, 4 do panel(axis, v, u - 0.08, u + 0.08, 0.9, h - 0.5, facing, FRAME, 2) end
          end
        end
      end
      local at = u0
      for _, g in ipairs(gaps) do
        stretch(axis, v, at, g[1], 0, h, facing)
        if g.sill then stretch(axis, v, g[1], g[2], 0, g.sill, facing) end -- (a window: the wall below its sill)
        stretch(axis, v, g[1], g[2], math.min(g.top or LINTEL, h), h, facing) -- above the opening
        if g.door and closed(g.door) then panel(axis, v, g[1], g[2], 0, LINTEL, facing, door, 4) end
        at = g[2]
      end
      stretch(axis, v, at, u1, 0, h, facing)
    end
  end
end

-- The whole layout as one mesh table (walls, floors, ceilings and doors, no furniture).
function interior.mesh(layout, closed)
  local mesh = { positions = {}, colors = {}, indices = {}, uvs = {} }
  for _, r in ipairs(layout.rooms) do walls(mesh, r, closed, require("interior.style").of(layout.kind)) end
  return mesh
end

-- Room i of the layout as two mesh tables: its walls with its furniture, and its lights (glowing parts), built in the
-- doll's frame (presentation). The furniture (interior/rooms.lua) is placed in the room's own frame: +x away from the
-- corridor (mirrored for rooms on the left), z along it.
function interior.room_mesh(layout, i, closed)
  local r = layout.rooms[i]
  local style = require("interior.style")
  local st = style.of(layout.kind)
  local mesh, glow = { positions = {}, colors = {}, indices = {}, uvs = {} }, { positions = {}, colors = {}, indices = {} }
  local blink = { { positions = {}, colors = {}, indices = {} }, { positions = {}, colors = {}, indices = {} } }
  walls(mesh, r, closed, st)
  local hull = require("dolls.hull")
  local cx, cz, side = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.side or 1
  -- parts (in a frame at ox, oz, mirrored for rooms on the left) into the room's meshes: solid, lit, and the two
  -- groups of lights that blink (main.lua pulses them)
  local function put(parts, ox, oz, sd)
    local groups = { {}, {}, {}, {} }
    for _, p in ipairs(parts) do
      local g = not p.glow and 1 or p.blink and p.blink + 2 or 2
      groups[g][#groups[g] + 1] = p
    end
    for g, out in ipairs({ mesh, glow, blink[1], blink[2] }) do
      local m = hull.build(groups[g], 1, g > 1 and "glow" or nil)
      local base = #out.positions // 3
      for v = 0, #m.positions // 3 - 1 do
        local n = #out.positions
        out.positions[n + 1], out.positions[n + 2], out.positions[n + 3] = ox + sd * m.positions[v * 3 + 1], m.positions[v * 3 + 2],
          oz + m.positions[v * 3 + 3]
        out.colors[n + 1], out.colors[n + 2], out.colors[n + 3] = m.colors[v * 3 + 1], m.colors[v * 3 + 2], m.colors[v * 3 + 3]
        if out.uvs then out.uvs[#out.uvs + 1], out.uvs[#out.uvs + 2] = 4, 0 end -- (furniture)
      end
      for t3 = 0, #m.indices // 3 - 1 do -- (mirrored rooms turn their triangles round)
        local a, b, c = m.indices[t3 * 3 + 1], m.indices[t3 * 3 + 2], m.indices[t3 * 3 + 3]
        if sd < 0 then b, c = c, b end
        out.indices[#out.indices + 1], out.indices[#out.indices + 2], out.indices[#out.indices + 3] = base + a, base + b, base + c
      end
    end
  end
  local t = r.type and require("interior.rooms").types[r.type]
  local w, d = r.x1 - r.x0, r.z1 - r.z0
  if t then
    local parts = t.parts(w, d)
    if st then -- (what a window would be hidden behind goes)
      local kept = {}
      for _, p in ipairs(parts) do if style.keep(r, p) then kept[#kept + 1] = p end end
      parts = kept
    end
    put(parts, cx, cz, side)
  end
  if st then
    local ctx = interior.context()
    if r.name == "corridor" then put(style.corridor(r, interior.room_height(r, st)), 0, 0, 1) end
    if r.docked then put(style.hangar(r), 0, 0, 1) end
    if t then
      put(style.parts(r, r.door and closed(r.name), ctx), cx, cz, side)
      for _, pic in ipairs(style.pictures(r, ctx, st.livery)) do -- pictures: quads the shader paints
        local x, y, z, hw, hh = pic[2], pic[3], pic[4], pic[5] / 2, pic[6] / 2
        local function at(px, py, pz) return { cx + side * px, py, cz + pz } end
        local a, b, c, e
        if pic[7] == "side" then a, b, c, e = at(x - hw, y - hh, z), at(x + hw, y - hh, z), at(x + hw, y + hh, z), at(x - hw, y + hh, z)
        elseif pic[7] == "door" then a, b, c, e = at(x, y - hh, z - hw), at(x, y - hh, z + hw), at(x, y + hh, z + hw), at(x, y + hh, z - hw)
        elseif pic[7] == "front" then a, b, c, e = at(x + hw, y - hh, z), at(x - hw, y - hh, z), at(x - hw, y + hh, z), at(x + hw, y + hh, z)
        else a, b, c, e = at(x, y - hh, z + hw), at(x, y - hh, z - hw), at(x, y + hh, z - hw), at(x, y + hh, z + hw) end
        if side < 0 then a, b, c, e = b, a, e, c end -- (mirrored: still facing out)
        style.picture(mesh, a, b, c, e, pic[1], pic[8], pic[9])
      end
    end
  end
  local fx = interior.fixture_parts(layout, i)
  if #fx > 0 then put(fx, 0, 0, 1) end
  local more = layout.structure and layout.structure(r) -- (a hull-true doll's own: ribs, columns, signs)
  if more and #more > 0 then put(more, 0, 0, 1) end
  return mesh, glow, blink
end

-- What stands at room i's fixtures (fix-jump-ship-scale: the lifts and ramps seen): in a hull-true doll's rooms a
-- lift's car (a frame open to the room, its doorway lit), and at a hangar's ramp the boarding lift up to its docked doll. Each
-- fixture in the first room that holds it; parts in the doll's frame.
local CAR_STEEL, CAR_DARK, CAR_LIT = { 0.68, 0.7, 0.73 }, { 0.42, 0.44, 0.48 }, { 0.4, 0.85, 1 }
function interior.fixture_parts(layout, i)
  local r, out = layout.rooms[i], {}
  local function holds(q, f) return f[2] >= q.x0 and f[2] <= q.x1 and f[3] >= q.z0 and f[3] <= q.z1 end
  for _, f in ipairs(layout.fixtures) do
    local lift, ramp = f[1] == "lift" and layout.hull_true and r.type ~= "lift", f[1] == "ramp" and r.docked == f.kind -- (a lift room has its catalog's cars)
    if (lift or ramp) and holds(r, f) then
      local first = true
      for j = 1, i - 1 do if holds(layout.rooms[j], f) then first = false break end end
      if first and lift then -- the car faces the room's middle
        local dx, dz = (r.x0 + r.x1) / 2 - f[2], (r.z0 + r.z1) / 2 - f[3]
        local along_x = math.abs(dx) > math.abs(dz)
        local sg = (along_x and dx or dz) < 0 and -1 or 1
        local function at(u, y, v) return along_x and { f[2] + sg * u, y, f[3] + v } or { f[2] + v, y, f[3] + sg * u } end
        local function size(u, y, v) return along_x and { u, y, v } or { v, y, u } end
        out[#out + 1] = { "box", at = at(0, 0.04, 0), size = size(2.6, 0.08, 2.6), color = CAR_DARK }
        out[#out + 1] = { "box", at = at(0, 3.3, 0), size = size(2.9, 0.25, 2.9), color = CAR_STEEL }
        for _, c in ipairs({ { 1.3, 1.3 }, { 1.3, -1.3 }, { -1.3, 1.3 }, { -1.3, -1.3 } }) do
          out[#out + 1] = { "box", at = at(c[1], 1.65, c[2]), size = size(0.16, 3.3, 0.16), color = CAR_STEEL }
        end
        out[#out + 1] = { "box", at = at(1.4, 2.75, 0), size = size(0.06, 0.08, 2.4), color = CAR_LIT, glow = true }
        out[#out + 1] = { "box", at = at(1.4, 1.4, 1.2), size = size(0.06, 2.7, 0.06), color = CAR_LIT, glow = true }
        out[#out + 1] = { "box", at = at(1.4, 1.4, -1.2), size = size(0.06, 2.7, 0.06), color = CAR_LIT, glow = true }
      elseif first then -- the boarding lift: its car on the floor, four rails up to the docked doll's hull and the lock there
        local x, z, dir = f[2], f[3], f.gate < 0 and -1 or 1
        local top = f.bay and f.gate - 4 * dir or interior.dock(f.kind).under
        out[#out + 1] = { "box", at = { x, 0.04, z }, size = { 2.6, 0.08, 2.6 }, color = CAR_DARK }
        for _, c in ipairs({ { 1.6, 1.6 }, { 1.6, -1.6 }, { -1.6, 1.6 }, { -1.6, -1.6 } }) do
          out[#out + 1] = { "strut", from = { x + c[1], 0, z + c[2] }, to = { x + c[1], top, z + c[2] }, size = { 0.22, 0.22 }, color = CAR_STEEL }
          out[#out + 1] = { "strut", from = { x + c[1] * 1.08, 0, z + c[2] * 1.08 }, to = { x + c[1] * 1.08, top, z + c[2] * 1.08 }, size = { 0.06, 0.06 }, color = CAR_LIT, glow = true }
        end
        local rings = math.min(40, math.max(1, math.floor(math.abs(top) / 12)))
        for k = 1, rings do
          local y = 3.4 * dir + (top - 3.4 * dir) * (k - 1) / rings
          for side = -1, 1, 2 do
            out[#out + 1] = { "box", at = { x + side * 1.6, y, z }, size = { 0.2, 0.25, 3.4 }, color = CAR_STEEL }
            out[#out + 1] = { "box", at = { x, y, z + side * 1.6 }, size = { 3.4, 0.25, 0.2 }, color = CAR_STEEL }
          end
        end
        for side = -1, 1, 2 do -- (the lock: closed round the car at its door, from the hull's skin on)
          local mid, tall = f.gate + 1.5, 9
          out[#out + 1] = { "box", at = { x + side * 2, mid, z }, size = { 0.2, tall, 4.2 }, color = CAR_DARK }
          out[#out + 1] = { "box", at = { x, mid, z + side * 2 }, size = { 4.2, tall, 0.2 }, color = CAR_DARK }
        end
      end
    end
  end
  return out
end

-- Room i's lamps in the doll's frame (presentation): {{x, y, z, color, intensity, radius, shadow}, ...}. Typed rooms
-- use their catalog's lamps (mirrored like the furniture); the corridor has a lamp every 8 m; doorways and hangars none
-- (main.lua lights the hangars by their size).
function interior.lights(layout, i)
  layout.lamps = layout.lamps or {}
  if layout.lamps[i] then return layout.lamps[i] end
  local r, out = layout.rooms[i], {}
  local t = r.type and require("interior.rooms").types[r.type]
  if r.lamps then out = r.lamps -- (rooms that bring their own: hull-true halls)
  elseif t and t.lights then
    local cx, cz, side = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.side or 1
    for _, l in ipairs(t.lights(r.x1 - r.x0, r.z1 - r.z0)) do
      local y = math.min(l[2], interior.room_height(r, require("interior.style").of(layout.kind)) - 0.5) -- (hung below the ceiling: no blown-out spot over it)
      out[#out + 1] = { cx + side * l[1], y, cz + l[3], l[4], l[5], l[6], l[7] }
    end
  elseif r.name == "corridor" then
    for z = r.z0 + 4, r.z1 - 2, 8 do out[#out + 1] = { 0, interior.HEIGHT - 0.5, z, { 0.95, 0.9, 0.8 }, 3, 7, true } end
  elseif r.name == "passage" then
    out[1] = { 0, interior.HEIGHT - 0.5, (r.z0 + r.z1) / 2, { 1, 0.7, 0.4 }, 2, 5 }
  end
  layout.lamps[i] = out
  return out
end

-- How far (x, z) is from room r (0 inside it).
function interior.distance(r, x, z)
  local dx = math.max(r.x0 - x, 0, x - r.x1)
  local dz = math.max(r.z0 - z, 0, z - r.z1)
  return math.sqrt(dx * dx + dz * dz)
end

interior.LOAD = 40      -- metres: rooms nearer than this are built and drawn
interior.UNLOAD = 70    -- metres: rooms farther than this are let go (their meshes freed)
interior.PER_FRAME = 2  -- rooms built at most each frame, so walking never stutters

-- Streams the rooms of a layout around (x, z) (presentation): cache = {[i] = {mesh, glow, key, offset}} for this doll
-- (each room's meshes round its own centre: draw them at offset = {x, 0, z} in the layout's frame);
-- make(mesh_table) turns a mesh table into something to draw (fk.gfx.mesh). Builds the near rooms (a few a frame; a
-- door's state is part of a room's key, so a door opening rebuilds its room), lets the far ones go, and returns the
-- rooms to draw now {entry, ...}. Hangars are always kept: they are big and plain, and seen from afar.
function interior.stream(cache, layout, x, z, closed, make)
  local built, out = 0, {}
  local styled = require("interior.style").of(layout.kind) ~= nil
  local rev = styled and interior.context().rev or 0 -- (a new find: the rooms that show it are built again)
  for i, r in ipairs(layout.rooms) do
    local dist = interior.distance(r, x, z)
    local e = cache[i]
    if dist <= (r.reach or interior.LOAD) or r.docked or r.name == "corridor" then -- (big halls are seen from afar: their reach)
      local key = r.name .. (r.door and closed(r.name) and "|shut" or "") .. (styled and ("|" .. rev) or "")
      for _, g in ipairs(r.open and r.open.x0 or {}) do if g.door and closed(g.door) then key = key .. "|" .. g.door end end
      for _, g in ipairs(r.open and r.open.x1 or {}) do if g.door and closed(g.door) then key = key .. "|" .. g.door end end
      if (not e or e.key ~= key) and built < interior.PER_FRAME then
        local m, g, bl = interior.room_mesh(layout, i, closed)
        -- (fix-jump-ship-scale: built round the room's own centre, so a room kilometres from the doll's origin keeps
        -- millimetre precision; the draw puts the offset back in its matrix, in double)
        local ox, oz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
        for _, t in ipairs({ m, g, bl[1], bl[2] }) do
          local pos = t.positions
          for v = 1, #pos, 3 do pos[v], pos[v + 2] = pos[v] - ox, pos[v + 2] - oz end
        end
        e = { mesh = make(m), glow = #g.indices > 0 and make(g) or nil, key = key, offset = { ox, 0, oz },
          blink = { #bl[1].indices > 0 and make(bl[1]) or false, #bl[2].indices > 0 and make(bl[2]) or false } }
        cache[i] = e
        built = built + 1
      end
      if e then out[#out + 1] = e end
    elseif e and dist > (r.reach and r.reach * 1.5 or interior.UNLOAD) then
      cache[i] = nil -- (garbage collection frees its mesh)
    end
  end
  return out
end

return interior

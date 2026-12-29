-- The Jump Ship's hull-true interior (jump-ship-interior spec, the Keel Line): its rooms in the hull's own frame
-- (metres; x to starboard, z to the bow), inside the keel plate, the spine and the bow tower, so their windows look
-- out at the real ship. Decks (interior.deck(kind, n) asks deck(n)):
--   1 the keel deck (y +70 m): seven stops (Stern, Frames 1-5, Bow) along the keel line, each with a concourse; at
--     Frames 1-5 a glass gallery each way across the keel plate to an end lounge at the frame ring, with a tram, and a
--     collar for each of the four stations of that frame's rack: clamp lifts up (or down) to their platforms;
--   2 the Crown, the bridge: a round glass hall 80 m across at the aft edge of the bow tower's top (30.8 km up), the
--     length of the ship below it, with a glass-floored observation balcony out over the tower's back face;
--   3 the Drop Ship hangar under the tower;
--   4-24 three decks under each stop (its district), corridors of rooms by theme;
--   25-44 the twenty clamp platforms: glass rooms just under (or over) each folded station, where it comes nearest the
--     keel, its status and a ramp into it.
local jsi = {}

local L = 220000                  -- the hull's unit (its length), metres
jsi.KEEL, jsi.CROWN, jsi.HANGAR = 1, 2, 3
jsi.LEVEL = { 70, 55, 40, 25 }    -- the keel deck's floor, then its districts' three decks
jsi.STOPS = {                     -- along the keel line, stern to bow: z, and the district's themes (interior.THEMES)
  { name = "Stern", z = -88000, themes = { "engineering", "engineering", "cargo" } },
  { name = "Frame 1", z = -69300, frame = 1, themes = { "hold", "cargo", "engineering" } },
  { name = "Frame 2", z = -36300, frame = 2, themes = { "research", "habitation", "research" } },
  { name = "Frame 3", z = -3300, frame = 3, themes = { "habitation", "habitation", "agriculture" } },
  { name = "Frame 4", z = 29700, frame = 4, themes = { "agriculture", "habitation", "research" } },
  { name = "Frame 5", z = 62700, frame = 5, themes = { "habitation", "research", "cargo" } },
  { name = "Bow", z = 95700, themes = { "crew", "crew quarters", "crew works" } },
}
-- What every district deck has for its people (crews spec, design §6b), by its place under the stop (the first deck
-- the families' school), and what each stop's middle deck has for the whole ship (stops' places).
jsi.TOWN = { { { "mess", 1 }, { "café", 1 }, { "bar", 1 }, { "school", 1 }, { "playground", 1, 2, 16 } },
  { { "mess", 1 }, { "café", 1 }, { "bar", 1 } }, { { "mess", 1 }, { "café", 1 }, { "bar", 1 }, { "market", 1, 2, 16 } } }
local PLACES = {
  { { "gym", 1 }, { "court", 1, 2, 20 } }, { { "gym", 1 }, { "pool", 1, 2, 20 } }, { { "theatre", 1, 2, 12 }, { "clinic", 1 } },
  { { "park", 1, 3, 30 }, { "arena", 1, 3, 30 } }, { { "pool", 1, 2, 20 }, { "court", 1, 2, 20 }, { "restaurant", 1 } },
  { { "clinic", 1 }, { "gym", 1 } }, { { "restaurant", 1 }, { "court", 1, 2, 20 } },
}
for s, stop in ipairs(jsi.STOPS) do stop.places = PLACES[s] end
jsi.CONCOURSE = { w = 120, d = 200, h = 12 }
jsi.GALLERY = { w = 30, h = 8, reach = 22000, segment = 500, lounge = 100 }
jsi.CROWN_AT = { z = 0.4425 * L, y = 0.14 * L + 0.3, r = 40 } -- (crews spec: at the tower top's aft edge; its floor 0.3 m
-- over the tower's roof, not in it)
jsi.BALCONY = { w = 20, d = 14 } -- the observation balcony aft of the Crown
jsi.KEEL_LINE = { accel = 9.81, top = 1000 }   -- the keel line: 1 g up to 1 km/s (about 2 min from frame to frame)
jsi.GALLERY_LINE = { accel = 4.9, top = 200 }  -- the galleries' trams: half a g up to 200 m/s
jsi.BOARDING = 4 + 3 -- (boarders come aboard into Frame 1's cargo deck: its first district deck)

local CREW = { -- the Bow's districts (the people who run the ship), and the hold boarders make for (thieves.lua)
  hold = { { "galley", 1 }, { "quarters", 2 }, { "workshop", 1 }, { "drone bay", 1 }, { "cargo deck", 1 } },
  crew = { { "clone bay", 1 }, { "galley", 1 }, { "quarters", 3 }, { "bath", 1 }, { "med bay", 1 } },
  ["crew quarters"] = { { "quarters", 4 }, { "bath", 1 }, { "lab", 1 }, { "workshop", 1 } },
  ["crew works"] = { { "life support", 1 }, { "engine room", 1 }, { "cargo deck", 1 }, { "drone bay", 1 } },
}

function jsi.district(s, k) return 3 + (s - 1) * 3 + k end
function jsi.platform(bay) return 24 + bay end

-- Bay i's station (the hull's bays, in metres): {x, y, z, frame (the frame at its stern end), up (the upper racks)}.
function jsi.bay(i)
  local at = require("dolls").by_id.jump_ship.bays.space_station.at[i]
  return { x = at[1] * L, y = at[2] * L, z = at[3] * L, frame = math.floor((at[3] - 0.073 + 0.315) / 0.15 + 0.5) + 1, up = at[2] > 0 }
end

-- Every deck's number, the keel deck first (interior.find and living.lua go through them all).
function jsi.decks()
  local out = {}
  for n = 1, 44 do out[n] = n end
  return out
end

-- Each stop's own colour (fix-jump-ship-scale: where am I at a glance), stern to bow: on its ribs, columns and signs.
jsi.COLOURS = { { 1, 0.35, 0.25 }, { 1, 0.62, 0.2 }, { 0.95, 0.9, 0.3 }, { 0.35, 0.95, 0.45 }, { 0.3, 0.8, 1 },
  { 0.55, 0.45, 1 }, { 0.95, 0.95, 1 } }
local STEEL, DARK = { 0.68, 0.7, 0.73 }, { 0.3, 0.32, 0.36 }

-- The colour at z along the keel: its nearest stop's.
function jsi.colour_at(z)
  local best, near = 1, math.huge
  for i, st in ipairs(jsi.STOPS) do
    if math.abs(st.z - z) < near then best, near = i, math.abs(st.z - z) end
  end
  return jsi.COLOURS[best], best
end

-- What gives a room its scale and speed (fix-jump-ship-scale, interior.room_mesh draws it): the keel line's tube a rib
-- and a lamp every 50 m with stripes on its floor every 5 m; the galleries a column pair every 25 m; the concourses
-- columns, two fountains and a sign board over each way out to the keel line. Parts in the hull's frame.
function jsi.structure(r)
  local out = {}
  local function add(p) out[#out + 1] = p end
  if r.name == "keel line" then
    for z = math.ceil(r.z0 / 5) * 5, r.z1 - 0.01, 5 do
      local rib, col = z % 50 == 0, jsi.colour_at(z)
      add({ "box", at = { 3.1, 0.012, z }, size = { 0.9, 0.02, 0.3 }, color = rib and col or STEEL, mirror = true })
      if rib then
        add({ "box", at = { 3.85, 3, z }, size = { 0.25, 6, 0.4 }, color = STEEL, mirror = true })
        add({ "box", at = { 0, 5.85, z }, size = { 8, 0.3, 0.4 }, color = STEEL })
        add({ "box", at = { 0, 5.68, z }, size = { 3, 0.05, 0.25 }, color = { 0.95, 0.95, 0.9 }, glow = true })
        add({ "box", at = { 3.71, 2.5, z }, size = { 0.04, 1.4, 0.3 }, color = col, glow = true, mirror = true })
      end
    end
  elseif r.name == "gallery" then
    local zc, col = (r.z0 + r.z1) / 2, jsi.colour_at((r.z0 + r.z1) / 2)
    for x = math.ceil(r.x0 / 25) * 25, r.x1 - 0.01, 25 do
      add({ "box", at = { x, 4, zc + 14.6 }, size = { 0.4, 8, 0.4 }, color = STEEL })
      add({ "box", at = { x, 4, zc - 14.6 }, size = { 0.4, 8, 0.4 }, color = STEEL })
      add({ "box", at = { x, 7.8, zc }, size = { 0.4, 0.4, 29.2 }, color = STEEL })
      add({ "box", at = { x, 7.55, zc }, size = { 0.2, 0.05, 6 }, color = col, glow = true })
    end
    add({ "box", at = { (r.x0 + r.x1) / 2, 0.012, zc }, size = { r.x1 - r.x0, 0.02, 3 }, color = DARK }) -- (the walkway over the glass)
  elseif r.name:find(" concourse$") then
    local zc = (r.z0 + r.z1) / 2
    local col = jsi.colour_at(zc)
    local h = r.height
    for _, x in ipairs({ -45, -22.5, 22.5, 45 }) do
      for z = -87.5, 87.5, 25 do
        add({ "box", at = { x, h / 2, zc + z }, size = { 0.8, h, 0.8 }, color = STEEL })
        add({ "box", at = { x, 3, zc + z }, size = { 0.84, 0.3, 0.84 }, color = col, glow = true })
      end
    end
    for _, x in ipairs({ -20, 20 }) do -- the fountains: a basin, its water lit in the stop's colour, a jet
      add({ "lathe", axis = "y", at = { x, 0, zc + 30 }, stations = { { 0, 6 }, { 0.6, 6 }, { 0.6, 5.6 } }, sides = 24, cap = true, color = STEEL })
      add({ "lathe", axis = "y", at = { x, 0.61, zc + 30 }, stations = { { 0, 5.6 }, { 0.02, 5.6 } }, sides = 24, cap = true, color = col, glow = true })
      add({ "lathe", axis = "y", at = { x, 0.6, zc + 30 }, stations = { { 0, 0.3 }, { 3, 0.1 } }, sides = 8, color = { 0.8, 0.95, 1 }, glow = true })
    end
    for _, sign in ipairs(jsi.signs(r)) do -- the boards: dark, framed in the stop's colour
      add({ "box", at = { sign[1], sign[2], sign[3] }, size = { 16, 3.2, 0.2 }, color = DARK })
      add({ "box", at = { sign[1], sign[2] + 1.65, sign[3] }, size = { 16.2, 0.12, 0.26 }, color = col, glow = true })
      add({ "box", at = { sign[1], sign[2] - 1.65, sign[3] }, size = { 16.2, 0.12, 0.26 }, color = col, glow = true })
    end
  end
  return out
end

-- The sign boards in a concourse r: {x, y, z, lines} over each way out to the keel line, the stop's name and how far
-- the ends are along the keel.
function jsi.signs(r)
  local zc = (r.z0 + r.z1) / 2
  local _, i = jsi.colour_at(zc)
  local st = jsi.STOPS[i]
  local function km(d) return string.format("%.1f KM", math.abs(d) / 1000) end
  local lines = { st.name:upper(), "BOW " .. km(jsi.STOPS[#jsi.STOPS].z - st.z) .. "   STERN " .. km(st.z - jsi.STOPS[1].z) }
  local out = {}
  for _, z in ipairs({ r.z0 + 0.3, r.z1 - 0.3 }) do out[#out + 1] = { 0, 8.5, z, lines } end
  return out
end

local function room(t, r)
  t.rooms[#t.rooms + 1] = r
  return r
end
local function free(t, x0, z0, x1, z1)
  t.free[#t.free + 1] = { x0 = math.min(x0, x1), z0 = math.min(z0, z1), x1 = math.max(x0, x1), z1 = math.max(z0, z1) }
end
local function fixture(t, f) t.fixtures[#t.fixtures + 1] = f return f end
local function lamp(x, y, z, power, radius) return { x, y, z, { 0.92, 0.95, 1 }, power or 4, radius or 14 } end
local function new(n, level, name) return { free = {}, doors = {}, fixtures = {}, rooms = {}, solid = {}, spawn = { 0, 0 },
  deck = n, kind = "jump_ship", hull_true = true, level = level, name = name, length = 2 * L, structure = jsi.structure } end

local function keel()
  local t = new(jsi.KEEL, jsi.LEVEL[1], "the keel deck")
  local C, G = jsi.CONCOURSE, jsi.GALLERY
  local bow = jsi.STOPS[#jsi.STOPS]
  t.spawn = { 0, bow.z + 40 }
  t.decks, t.seat_deck, t.boarding_deck = jsi.decks(), jsi.CROWN, jsi.BOARDING
  local bays = {} -- [frame][side][up] = bay
  for i = 1, #require("dolls").by_id.jump_ship.bays.space_station.at do
    local b = jsi.bay(i)
    bays[b.frame] = bays[b.frame] or { [-1] = {}, [1] = {} }
    bays[b.frame][b.x > 0 and 1 or -1][b.up] = i
  end
  for s, stop in ipairs(jsi.STOPS) do
    local z = stop.z
    local open = { z0 = s > 1 and { { -4, 4 } } or nil, z1 = s < #jsi.STOPS and { { -4, 4 } } or nil, x0 = {}, x1 = {} }
    if stop.frame then open.x0[1], open.x1[1] = { z - G.w / 2, z + G.w / 2 }, { z - G.w / 2, z + G.w / 2 } end
    if s == #jsi.STOPS then open.z1 = { { -22, -18 } } end -- (the Crown's express lift leaves through the front wall)
    room(t, { name = stop.name:lower() .. " concourse", x0 = -C.w / 2, z0 = z - C.d / 2, x1 = C.w / 2, z1 = z + C.d / 2,
      height = C.h, open = open, glass = { ceiling = true }, reach = 400,
      lamps = { lamp(-30, C.h - 1, z - 50, 8, 40), lamp(30, C.h - 1, z - 50, 8, 40), lamp(-30, C.h - 1, z + 50, 8, 40), lamp(30, C.h - 1, z + 50, 8, 40) } })
    free(t, -C.w / 2 + 0.3, z - C.d / 2 + 0.3, C.w / 2 - 0.3, z + C.d / 2 - 0.3)
    for _, x in ipairs({ -45, -22.5, 22.5, 45 }) do -- (jsi.structure's columns and fountains are walked round)
      for dz = -87.5, 87.5, 25 do t.solid[#t.solid + 1] = { x0 = x - 0.7, z0 = z + dz - 0.7, x1 = x + 0.7, z1 = z + dz + 0.7 } end
    end
    for _, x in ipairs({ -20, 20 }) do t.solid[#t.solid + 1] = { x0 = x - 6.3, z0 = z + 23.7, x1 = x + 6.3, z1 = z + 36.3 } end
    fixture(t, { "lift", -40, z - 60, to = jsi.district(s, 1) })
    if s == #jsi.STOPS then
      -- the express lift to the Crown: level through the front wall to under the Crown's own lift, then straight up its
      -- glass shaft (via: the shaft's foot, in the hull's frame)
      fixture(t, { "lift", -20, z + C.d / 2 - 3, to = jsi.CROWN, via = { -20, jsi.CROWN_AT.z - 26 } })
      -- its tunnel through the bow to the shaft's foot (drawn only: not walked), lit every 100 m
      local z0, z1 = z + C.d / 2, jsi.CROWN_AT.z - 26 + 4
      local n = math.ceil((z1 - z0) / 1000)
      for k = 0, n - 1 do
        local a, b = z0 + (z1 - z0) * k / n, z0 + (z1 - z0) * (k + 1) / n
        local lamps = {}
        for lz = a + 50, b, 100 do lamps[#lamps + 1] = lamp(-20, 4.5, lz, 3, 60) end
        room(t, { name = "express lift tunnel", x0 = -22.5, z0 = a, x1 = -17.5, z1 = b, height = 5, reach = 2000, -- (seen all the way along: rooms stream round where the rider got in)
          open = { z0 = { k == 0 and { -22, -18 } or { -22.5, -17.5 } }, z1 = k < n - 1 and { { -22.5, -17.5 } } or nil }, lamps = lamps })
      end
      fixture(t, { "lift", 40, z + 60, to = jsi.HANGAR })
      fixture(t, { "exit", 0, z + 90 }) -- (docked at Harbour: the boarding lift down into its berth)
    end
    local nxt = jsi.STOPS[s + 1]
    if nxt then -- the keel line's tube to the next stop: a walkway beside the rails, glass above and to the sides
      local z0, z1 = z + C.d / 2, nxt.z - C.d / 2
      free(t, -3.7, z0 - 1, 3.7, z1 + 1)
      local n = math.ceil((z1 - z0) / 1000)
      for k = 0, n - 1 do
        local a, b = z0 + (z1 - z0) * k / n, z0 + (z1 - z0) * (k + 1) / n
        room(t, { name = "keel line", x0 = -4, z0 = a, x1 = 4, z1 = b, height = 6, reach = 300,
          open = { z0 = { { -4, 4 } }, z1 = { { -4, 4 } } }, glass = { ceiling = true, x0 = true, x1 = true },
          lamps = { lamp(0, 5, (a + b) / 2, 3, 30) } })
      end
    end
    if stop.frame then -- the galleries across the keel plate, each with its tram, collars and an end lounge
      for _, side in ipairs({ -1, 1 }) do
        local line = stop.name .. (side < 0 and " port" or " starboard")
        local x0 = C.w / 2
        free(t, side * (x0 - 1), z - G.w / 2 + 0.3, side * (G.reach + 1), z + G.w / 2 - 0.3)
        local n = math.ceil((G.reach - x0) / G.segment)
        for k = 0, n - 1 do
          local a, b = x0 + (G.reach - x0) * k / n, x0 + (G.reach - x0) * (k + 1) / n
          local seg = { name = "gallery", x0 = math.min(side * a, side * b), z0 = z - G.w / 2, x1 = math.max(side * a, side * b),
            z1 = z + G.w / 2, height = G.h, reach = 600, open = { x0 = { { z - G.w / 2, z + G.w / 2 } }, x1 = { { z - G.w / 2, z + G.w / 2 } } },
            glass = { floor = true, ceiling = true, z0 = true, z1 = true }, lamps = {} }
          for x = a + 50, b, 100 do seg.lamps[#seg.lamps + 1] = lamp(side * x, G.h - 0.8, z, 3, 30) end
          room(t, seg)
        end
        local lx = G.reach
        room(t, { name = "end lounge", x0 = math.min(side * lx, side * (lx + G.lounge)), z0 = z - 40, x1 = math.max(side * lx, side * (lx + G.lounge)),
          z1 = z + 40, height = 10, reach = 600, open = { [side > 0 and "x0" or "x1"] = { { z - G.w / 2, z + G.w / 2 } } },
          glass = { floor = true, ceiling = true, x0 = true, x1 = true, z0 = true, z1 = true },
          lamps = { lamp(side * (lx + 50), 9, z, 5, 50) } })
        free(t, side * (lx - 1), z - 39.7, side * (lx + G.lounge - 0.3), z + 39.7)
        fixture(t, { "tram", side * (C.w / 2 - 10), z, stop = stop.name .. " concourse", line = line, accel = jsi.GALLERY_LINE.accel, top = jsi.GALLERY_LINE.top })
        local collar = math.abs(jsi.bay(bays[stop.frame][side][true]).x)
        fixture(t, { "tram", side * collar, z, stop = "station collar", line = line, accel = jsi.GALLERY_LINE.accel, top = jsi.GALLERY_LINE.top })
        fixture(t, { "tram", side * (lx + 50), z, stop = "end lounge", line = line, accel = jsi.GALLERY_LINE.accel, top = jsi.GALLERY_LINE.top })
        fixture(t, { "lift", side * collar, z + 12, to = jsi.platform(bays[stop.frame][side][true]) }) -- up to the station above
        fixture(t, { "lift", side * collar, z - 12, to = jsi.platform(bays[stop.frame][side][false]) }) -- down to the one below
      end
    end
  end
  for s = #jsi.STOPS, 1, -1 do -- the keel line's stops, from the Bow (where the Commander comes aboard) aft
    fixture(t, { "tram", 0, jsi.STOPS[s].z, stop = jsi.STOPS[s].name, line = "keel", accel = jsi.KEEL_LINE.accel, top = jsi.KEEL_LINE.top })
  end
  return t
end

local function crown()
  local c, B = jsi.CROWN_AT, jsi.BALCONY
  local t = new(jsi.CROWN, c.y, "the Crown")
  local R = c.r
  local gap = math.asin(B.w / 2 / R) -- (the ring open aft into the balcony)
  room(t, { name = "the Crown", x0 = -R, z0 = c.z - R, x1 = R, z1 = c.z + R, round = R, height = 9, reach = 1000,
    gap = { 1.5 * math.pi - gap, 1.5 * math.pi + gap }, glints = true,
    lamps = { lamp(0, 8, c.z, 8, 60), lamp(-22, 8, c.z, 4, 30), lamp(22, 8, c.z, 4, 30) } })
  -- the observation balcony: glass underfoot, overhead and round three sides (its sill the rail), the ship below
  local bz1 = c.z - R + 1.5
  room(t, { name = "observation balcony", x0 = -B.w / 2, z0 = bz1 - B.d, x1 = B.w / 2, z1 = bz1, height = 6, reach = 1000,
    glass = { floor = true, ceiling = true, x0 = true, x1 = true, z0 = true }, open = { z1 = { { -B.w / 2, B.w / 2 } } },
    lamps = { lamp(0, 5, bz1 - B.d / 2, 2, 16) } })
  free(t, -B.w / 2 + 0.6, bz1 - B.d + 0.6, B.w / 2 - 0.6, c.z - R + 4)
  for j = 0, 9 do -- the round floor as strips (each as wide as its narrower end allows)
    local a, b = c.z - R + j * 2 * R / 10, c.z - R + (j + 1) * 2 * R / 10
    local far = math.max(math.abs(a - c.z), math.abs(b - c.z))
    local half = math.sqrt(math.max(0, R * R - far * far)) - 0.6
    if half > 1 then free(t, -half, a - 0.01, half, b + 0.01) end
  end
  t.seat = { 0, c.z }
  t.spawn = { 0, c.z - R + 12 }
  fixture(t, { "seat", 1.2, c.z - 0.5 })
  fixture(t, { "lift", -20, c.z - 26, to = jsi.KEEL }) -- (over the express lift's shaft: the keel deck's lift has its via)
  return t
end

local function hangar()
  local t = new(jsi.HANGAR, -0.03 * L, "the Drop Ship hangar")
  local x0, x1, z0, z1 = -0.035 * L, 0.035 * L, 0.44 * L, 0.5 * L
  room(t, { name = "Drop Ship hangar", x0 = x0, z0 = z0, x1 = x1, z1 = z1, docked = "drop_ship" })
  free(t, x0 + 0.3, z0 + 0.3, x1 - 0.3, z1 - 0.3)
  local cz, dock = (z0 + z1) / 2, require("dolls").by_id.drop_ship.dock
  fixture(t, { "lift", 0, z0 + 20, to = jsi.KEEL })
  fixture(t, { "ramp", 0, cz + dock.z, kind = "drop_ship", gate = dock.gate })
  t.spawn, t.closed = { 0, z0 + 30 }, true -- (closed: no windows, the hull round it is not drawn)
  return t
end

-- A district deck: a corridor of rooms (interior's own builder), the lift at its start, placed under its stop.
local function district(s, k)
  local interior = require("interior")
  local stop = jsi.STOPS[s]
  local theme = stop.themes[k]
  local plan = { { name = "lift", type = "lift", slots = 1, width = 9 } }
  local list = CREW[theme]
  if not list then for _, th in ipairs(interior.THEMES) do if th[1] == theme then list = th[2] end end end
  interior.add_rooms(plan, list)
  interior.add_rooms(plan, jsi.TOWN[k]) -- (crews spec: each district a town)
  interior.add_rooms(plan, k == 2 and stop.places or {})
  local catalog = require("interior.rooms").types
  local free_, doors, fixtures, rooms, spine, corridor = interior.corridor_rooms(plan, catalog)
  corridor.open.z1 = nil
  local n = jsi.district(s, k)
  for _, f in ipairs(fixtures) do -- the lift: up to the deck above (the keel deck from the first), down to the next
    if f[1] == "lift" then f.to = f.dir < 0 and (k == 1 and jsi.KEEL or n - 1) or (k < 3 and n + 1 or nil) end
  end
  local kept = {}
  for _, f in ipairs(fixtures) do if f[1] ~= "lift" or f.to then kept[#kept + 1] = f end end
  local t = interior.furnish({ free = free_, doors = doors, fixtures = kept, rooms = rooms, spawn = { 0, 2 }, length = spine,
    deck = n, kind = "jump_ship", hull_true = true, closed = true, level = jsi.LEVEL[k + 1], origin = { 30, stop.z + 110 },
    theme = theme, name = stop.name:lower() .. " " .. theme .. " deck" }, catalog)
  return t
end

-- Where a folded station comes nearest the keel on its middle line: {dz, dy} from its centre (the lowest point of its
-- folded hull within 30 m of the middle, found once in its mesh; stations above and below the keel are the same).
local nearest
local function closest()
  if nearest then return nearest end
  local dolls = require("dolls")
  local m = require("dolls.hull").stowed(dolls.by_id.space_station, nil, dolls.by_id.jump_ship.bays.space_station.turn)
  local best = { 0, 0 }
  for v = 1, #m.positions, 3 do
    if math.abs(m.positions[v]) < 30 and m.positions[v + 1] < best[2] then best = { m.positions[v + 2], m.positions[v + 1] } end
  end
  nearest = best
  return best
end

local function platform(i)
  local b = jsi.bay(i)
  local c = closest() -- (the platform under its nearest part: a folded ring's rim)
  local z = b.z + c[1]
  local level = b.up and b.y + c[2] - 20 or b.y - c[2] + 14 -- (6 m of room, its glass 14 m short of the rim)
  local t = new(jsi.platform(i), level, "station " .. i .. "'s platform")
  local x0, x1, z0, z1 = b.x - 20, b.x + 20, z - 20, z + 20
  room(t, { name = "clamp platform", x0 = x0, z0 = z0, x1 = x1, z1 = z1, height = 6, reach = 200,
    glass = { ceiling = b.up, floor = not b.up, x0 = true, x1 = true, z0 = true, z1 = true },
    lamps = { lamp(b.x, 5.2, z0 + 20, 4, 25) } })
  free(t, x0 + 0.3, z0 + 0.3, x1 - 0.3, z1 - 0.3)
  fixture(t, { "lift", b.x - 12, z0 + 3, to = jsi.KEEL })
  fixture(t, { "status", b.x + 12, z0 + 3, bay = i })
  fixture(t, { "ramp", b.x, z1 - 4, kind = "space_station", bay = i, gate = b.up and 24 or -18 })
  t.spawn = { b.x - 12, z0 + 5 }
  t.length = 40
  return t
end

-- Where the visor points aboard (tram.waypoint), or nil: walk on its deck; contract (contracts.active()). Docked at
-- Harbour with no contract or a finished one, the boarding lift; otherwise the seat in the Crown. The way there: a deck's lift
-- up to the keel deck, the keel line to the Bow, the Bow's lift up to the Crown. {x, z, label} on the walk's deck.
function jsi.waypoint(walk, contract)
  if walk.lift or walk.ride then return nil end
  local deck = walk.deck or jsi.KEEL
  local here = require("interior").deck("jump_ship", deck)
  local out = walk.docked and (not contract or contract.complete)
  local function find(name, test)
    for _, f in ipairs(here.fixtures) do if f[1] == name and (not test or test(f)) then return f end end
  end
  if deck == jsi.CROWN then
    if out then local f = find("lift") return { f[2], f[3], "LIFT" } end
    local f = find("seat") return { f[2], f[3], "SEAT" }
  end
  if deck ~= jsi.KEEL then -- (up a deck at a time to the keel deck: the lift with the lowest deck it goes to)
    local best
    for _, f in ipairs(here.fixtures) do if f[1] == "lift" and (not best or f.to < best.to) then best = f end end
    return best and { best[2], best[3], "LIFT" }
  end
  local bow = jsi.STOPS[#jsi.STOPS].z
  if math.abs(walk.z - bow) > jsi.CONCOURSE.d then -- (away from the Bow: the keel line's nearest stop, or out in a
    local gallery = math.abs(walk.x) > jsi.CONCOURSE.w / 2 -- gallery, its own tram's nearest stop first)
    local best, near = nil, math.huge
    for _, f in ipairs(here.fixtures) do
      local d = (f[2] - walk.x) ^ 2 + (f[3] - walk.z) ^ 2
      if f[1] == "tram" and (f.line == "keel") ~= gallery and d < near then best, near = f, d end
    end
    return { best[2], best[3], gallery and "TRAM" or "KEEL LINE" }
  end
  if out then local f = find("exit") return { f[2], f[3], "LIFT" } end
  local f = find("lift", function(g) return g.to == jsi.CROWN end)
  return { f[2], f[3], "CROWN LIFT" }
end

-- The stations' cues aboard (presentation): a lamp at each collar's clamp lift on the keel deck and the screen on each
-- platform, lit green while the station is aboard and amber once it is out. {{x, z, y, ready}, ...} on that deck.
function jsi.cues(layout, held)
  local out = {}
  for _, f in ipairs(layout.fixtures) do
    if f[1] == "lift" and f.to and f.to > 24 then out[#out + 1] = { f[2], f[3], 2.8, held >= f.to - 24 }
    elseif f[1] == "status" then out[#out + 1] = { f[2], f[3], 1.4, held >= f.bay } end
  end
  return out
end

-- Deck n's layout.
function jsi.deck(n)
  if n == jsi.KEEL then return keel() end
  if n == jsi.CROWN then return crown() end
  if n == jsi.HANGAR then return hangar() end
  if n <= 24 then return district((n - 4) // 3 + 1, (n - 4) % 3 + 1) end
  return platform(n - 24)
end

return jsi

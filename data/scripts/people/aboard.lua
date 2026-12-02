-- crews spec: the crews drawn where they are (presentation: reads the rosters, changes nothing).
--   aboard.bridge(cache, d, c, eye, yaw, now, viewer) draws doll d's officers on watch at their stations on its bridge,
--   seated and typing: c is the built cockpit (its stations, in metres around the eye), eye and yaw the cockpit's
--   frame, viewer the camera's point (for the level of detail). cache keeps the officers' looks and figures.
--   aboard.update(cache, d, t, alarm) builds, a slice a frame, who is in which room at ship time t (a quarter hour at a
--   time); aboard.people(cache, d, layout, x, z) says who of them the Commander at (x, z) meets (the nearest rooms
--   first, the budget at most); aboard.draw(cache, d, layout, x, z, frame, now, viewer) draws them.
--   aboard.riders(cache, d, n) are those riding with the Commander in a keel car or a lift.
local crews = require("crews")
local look = require("people.look")
local figure = require("people.figure")
local mat4 = require("mat4")
local cockpit = require("dolls.cockpit")
local interior = require("interior")

local aboard = {}
aboard.BUILDS = 2      -- new figures made a frame at most (each takes about 10 ms)
aboard.BUDGET = 30     -- people drawn at once at most, the nearest first
aboard.SLICE = 2000    -- people placed a frame while the index of who is where builds
aboard.QUARTER = 900   -- seconds: the index is for a quarter hour of ship time
aboard.KEEP = 120      -- figures kept; the longest unseen go first
aboard.LOOK = 4        -- metres: people this near turn their heads to the Commander

-- The uniform's colour from the doll's livery (interior/style.lua: 0..1): one of four working colours.
local function livery(d)
  local st = require("dolls").by_id[d.kind].style
  return math.floor((st and st.livery or 0) * 4) % 4 + 1
end

-- The look and dress of person p (an officer, or anyone from crews.person), kept in cache by their id.
function aboard.person(cache, d, p)
  local e = cache[p.id]
  if not e then
    local l = look.describe(p.look.seed, p.look.opts)
    e = { look = l, dress = look.uniform(p.dept or "ops", livery(d), { child = p.child, seed = p.look.seed }) }
    cache[p.id] = e
  end
  return e
end

-- Makes person p's figure if the frame's allowance lasts; true once it has one.
local function figured(cache, e)
  cache.frame = cache.frame or { n = 0 }
  e.seen = cache.frame.n
  if not e.fig and (cache.frame.built or 0) < aboard.BUILDS then
    e.fig, cache.frame.built = figure.get(e.look, e.dress), (cache.frame.built or 0) + 1
  end
  return e.fig ~= nil
end

-- A new frame: the allowance of new figures again, and the figures unseen longest let go once there are too many.
function aboard.frame(cache)
  cache.frame = cache.frame or { n = 0 }
  cache.frame.n, cache.frame.built = cache.frame.n + 1, 0
  local kept = {}
  for id, e in pairs(cache) do if type(e) == "table" and e.fig then kept[#kept + 1] = { id, e.seen or 0 } end end
  if #kept <= aboard.KEEP then return end
  table.sort(kept, function(a, b) return a[2] < b[2] end)
  for k = 1, #kept - aboard.KEEP do cache[kept[k][1]] = nil end
end

local function head(place, viewer, p) -- (people near the Commander turn their heads to them)
  local dx, dy, dz = viewer[1] - place[13], viewer[2] - place[14] - 1.5, viewer[3] - place[15]
  local d = math.sqrt(dx * dx + dz * dz)
  if d < aboard.LOOK then
    p.look = { math.atan(dx * place[1] + dz * place[3], dx * place[9] + dz * place[11]), math.atan(dy, math.max(d, 0.3)) }
  end
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- The officers of doll d (crews.officers), with whether each is on watch at ship time t.
function aboard.on_watch(d, t)
  local out = {}
  for k, o in ipairs(crews.officers(d)) do out[k] = crews.where(o, t).place == "work" end
  return out
end

function aboard.bridge(cache, d, c, eye, yaw, now, viewer)
  if not (d and c and c.stations and #c.stations > 0) then return 0 end
  local cy, sy = math.cos(yaw or 0), math.sin(yaw or 0)
  local m = { cy, 0, -sy, 0, 0, 1, 0, 0, sy, 0, cy, 0, eye[1], eye[2], eye[3], 1 }
  local drawn, t = 0, crews.clock()
  for k, o in ipairs(crews.officers(d)) do
    local st = c.stations[k]
    local e = st and crews.where(o, t).place == "work" and aboard.person(cache, d, o) -- (on watch: two watches in three)
    if e and figured(cache, e) then
      local place = mat4.multiply(m, mat4.multiply(mat4.translation(st[1], -cockpit.EYE, st[2]), mat4.rotation_y(st[3])))
      local p = { kind = "type", t = now + k * 1.7, seat = 0.45 }
      figure.draw(e.fig, place, p, head(place, viewer, p), { slice = "local" })
      drawn = drawn + 1
    end
  end
  return drawn
end

-- The rooms of a doll kind by what they are for: {[type] = {{deck, name}, ...}} in deck order, hangars as "hangar".
local places = {}
function aboard.places(kind)
  if places[kind] then return places[kind] end
  local out, last = {}, interior.decks(kind)
  if kind == "jump_ship" then last = require("dolls.jump_ship_interior").platform(1) - 1 end -- (not the clamp platforms)
  for n = 1, last do
    for _, r in ipairs(interior.deck(kind, n).rooms) do
      local t = r.docked and "hangar" or r.type
      if t then
        out[t] = out[t] or {}
        out[t][#out[t] + 1] = { n, r.name }
      end
    end
  end
  places[kind] = out
  return out
end

-- The room person p's day puts them in, from where's answer w: {deck, name} or nil (on the bridge, or a place the doll
-- does not have). Boarders aboard: everyone but the officers in their cabins.
function aboard.target(kind, p, w, alarm)
  local pl = aboard.places(kind)
  local t, key
  if alarm and not p.officer then t, key = "quarters", p.cabin
  elseif w.place == "work" then t, key = p.workplace, p.index
  elseif w.place == "mess" then t, key = pl.mess and "mess" or "galley", p.mess
  elseif w.place == "cabin" then t, key = "quarters", p.cabin
  elseif w.place == "pastime" then t, key = w.room, p.index
  else t, key = w.place, p.family or p.index end -- (school and playground: a family's children together)
  local list = pl[t]
  return list and list[(key - 1) % #list + 1] -- shortcut: places spread over the whole doll, not kept to a home district
end

-- Builds the index of who is where for doll d at ship time t, a slice a frame: true once the quarter hour's is ready.
function aboard.update(cache, d, t, alarm)
  local key = d and crews.state().of[d.id]
  if not key then return false end
  local q = math.floor(t / aboard.QUARTER)
  local bucket = q .. (alarm and "!" or "")
  cache.index = cache.index or {}
  local function fresh() return { bucket = bucket, t = q * aboard.QUARTER, i = 0, rooms = {}, moving = {}, riders = {} } end
  local x = cache.index[key]
  if not x then x = fresh() cache.index[key] = x end
  if x.bucket ~= bucket and not (x.next and x.next.bucket == bucket) then x.next = fresh() end -- (the old one drawn meanwhile)
  local b = x.bucket == bucket and x or x.next
  if b.ready then return true end
  local n = crews.count(d.kind)
  for i = b.i + 1, math.min(n, b.i + aboard.SLICE) do
    local p = crews.person(key, i)
    local w = crews.where(p, b.t + aboard.QUARTER / 2)
    local at = aboard.target(d.kind, p, w, alarm)
    if at and not (alarm and p.officer) then
      local room = at[1] .. "/" .. at[2]
      if w.moving and not alarm then
        b.moving[at[1]] = b.moving[at[1]] or {}
        b.moving[at[1]][#b.moving[at[1]] + 1] = { i, at[2] }
        b.riders[#b.riders + 1] = i
      else
        b.rooms[room] = b.rooms[room] or {}
        b.rooms[room][#b.rooms[room] + 1] = i
      end
    end
  end
  b.i = math.min(n, b.i + aboard.SLICE)
  if b.i >= n then
    b.ready = true
    if b ~= x then cache.index[key] = b end
  end
  return cache.index[key].ready == true
end

-- Where people are in room r: its type's spots, or (none of its own) points on a grid in its free floor; room frame.
local spotted = setmetatable({}, { __mode = "k" })
local function spots_of(layout, r)
  spotted[r] = spotted[r] or aboard.spots(layout, r)
  return spotted[r]
end
function aboard.spots(layout, r)
  local t = r.type and require("interior.rooms").types[r.type]
  local w, dp = r.x1 - r.x0, r.z1 - r.z0
  if t and t.spots then return t.spots(w, dp) end
  local out, cx, cz, side = {}, (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.side or 1
  local step = math.max(2, math.min(w, dp) / 4)
  for gz = -dp / 2 + step / 2, dp / 2 - step / 2 + 1e-9, step do
    for gx = -w / 2 + step, w / 2 - step / 2 + 1e-9, step do
      if interior.free(layout, cx + side * gx, cz + gz, function() return false end) then
        out[#out + 1] = { gx, gz, (#out % 4) * math.pi / 2, "stand" }
      end
    end
  end
  return out
end

-- Who of doll d the Commander at (x, z) on layout meets: {{i, x, z, yaw, kind, seat}, ...} in the layout's frame, the
-- nearest rooms first, aboard.BUDGET at most; the people on their way along the corridor walk to their rooms' doors.
function aboard.people(cache, d, layout, x, z)
  local key = d and crews.state().of[d.id]
  local idx = key and cache.index and cache.index[key]
  if not (idx and idx.ready) then return {} end
  local deck = layout.deck or 1
  local near = {}
  for _, r in ipairs(layout.rooms) do
    local dist = interior.distance(r, x, z)
    if r.name and dist <= interior.LOAD and idx.rooms[deck .. "/" .. r.name] then near[#near + 1] = { r, dist } end
  end
  table.sort(near, function(a, b) return a[2] < b[2] end)
  local out = {}
  local corridor = layout.rooms[1] and layout.rooms[1].name == "corridor" and layout.rooms[1]
  for _, m in ipairs(corridor and layout.spawn and idx.moving[deck] or {}) do -- (on their way: from the lift to the door, over the quarter hour)
    if #out >= aboard.BUDGET / 3 then break end
    for _, r in ipairs(layout.rooms) do
      if r.name == m[2] and r.door then
        local f = ((crews.clock() / aboard.QUARTER) + m[1] * 0.37) % 1
        local wz = layout.spawn[2] + (r.door.z - layout.spawn[2]) * f
        local wx = m[1] % 2 == 0 and 0.6 or -0.6
        if math.abs(wz - z) < interior.LOAD and (wx - x) ^ 2 + (wz - z) ^ 2 > 1.5 * 1.5 then -- (they step round the Commander)
          out[#out + 1] = { m[1], wx, wz, r.door.z > layout.spawn[2] and 0 or math.pi, "walk" }
        end
        break
      end
    end
  end
  for _, n in ipairs(near) do
    local r = n[1]
    local cx, cz, side = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.side or 1
    local spots = spots_of(layout, r)
    for k, i in ipairs(idx.rooms[deck .. "/" .. r.name]) do
      local s = spots[k]
      if not s or #out >= aboard.BUDGET then break end
      out[#out + 1] = { i, cx + side * s[1], cz + s[2], side > 0 and s[3] or -s[3], s[4], s.seat }
    end
    if #out >= aboard.BUDGET then break end
  end
  return out
end

-- Those riding with the Commander (on their way somewhere this quarter hour): up to n person numbers.
function aboard.riders(cache, d, n)
  local key = d and crews.state().of[d.id]
  local idx = key and cache.index and cache.index[key]
  local out = {}
  for k = 1, math.min(n, idx and idx.ready and #idx.riders or 0) do out[k] = idx.riders[k] end
  return out
end

-- A docking, a landing or a jump (crews spec, reactions): for a few seconds everyone drawn looks up and out. Returns
-- the name of whoever the Commander last met nearest (to say a line), or nil when nobody was about.
aboard.REACT = 6
function aboard.react(cache, now)
  cache.react_until = now + aboard.REACT
  local n = cache.nearest
  return n and cache.frame and cache.frame.n - n[2] <= 1 and n[1] or nil
end

-- Draws person i of doll d at a matrix, posed; returns 1 when drawn (its figure made), else 0.
local function draw_one(cache, d, i, place, p, viewer)
  local person = crews.person(crews.state().of[d.id], i)
  local e = aboard.person(cache, d, person)
  if not figured(cache, e) then return 0 end
  local dist = head(place, viewer, p)
  if cache.react_until and p.now and p.now < cache.react_until then
    p.look = { (i % 2 == 0 and 0.6 or -0.6), 0.35 } -- (out of the nearest window)
  end
  if not cache.nearest or cache.nearest[2] ~= cache.frame.n then cache.nearest = { person.name, cache.frame.n } end
  figure.draw(e.fig, place, p, dist, { slice = "local" })
  return 1
end

-- Draws the people the Commander at (x, z) meets on layout (frame: chain.interior_frame's); returns how many.
function aboard.draw(cache, d, layout, x, z, frame, now, viewer)
  local chain = require("chain")
  local drawn = 0
  for k, s in ipairs(aboard.people(cache, d, layout, x, z)) do
    local at = chain.frame_point(frame, s[2], 0, s[3])
    local place = mat4.multiply(chain.frame_matrix({ x = at[1], y = at[2], z = at[3], yaw = frame.yaw }), mat4.rotation_y(s[4]))
    local p = { kind = s[5] == "stand" and (k % 3 == 0 and "talk" or "stand") or s[5], t = now + k * 1.3, seat = s[6], now = now }
    drawn = drawn + draw_one(cache, d, s[1], place, p, viewer)
  end
  return drawn
end

-- Draws person (or officer) p of doll d's 48 x 48 portrait at (x, y) on the HUD (its figure made at once if need be).
function aboard.portrait(cache, d, p, x, y)
  local e = aboard.person(cache, d, p)
  e.fig = e.fig or figure.get(e.look, e.dress)
  figure.draw_portrait(figure.portrait(e.fig), x, y)
end

-- Whom the Commander at (x, z) faces among those met: the nearest within reach, or nil ({doll, person, name}).
function aboard.pointed(cache, d, layout, x, z)
  local best, bd = nil, interior.REACH * interior.REACH
  for _, s in ipairs(aboard.people(cache, d, layout, x, z)) do
    local dd = (s[2] - x) ^ 2 + (s[3] - z) ^ 2
    if dd < bd then best, bd = s[1], dd end
  end
  return best and { doll = d.id, person = best, name = crews.person(crews.state().of[d.id], best).name } or nil
end

-- Draws n riders standing round the Commander's eye (a keel car: along it; a lift: round the cabin), facing forward.
aboard.CAR = { { -0.9, 1.6 }, { 0.9, 1.1 }, { -0.9, -1.5 }, { 0.9, -2.3 }, { 0, 2.7 }, { 0.8, 3.0 }, { -0.8, -3.0 }, { 0, -2.9 } }
aboard.LIFT = { { -0.8, 0.7 }, { 0.8, 0.6 }, { 0.7, -0.7 } }
function aboard.draw_riders(cache, d, eye, yaw, slots, now, viewer)
  local drawn = 0
  for k, i in ipairs(aboard.riders(cache, d, #slots)) do
    local s = slots[k]
    local c, sn = math.cos(yaw), math.sin(yaw)
    local place = { c, 0, -sn, 0, 0, 1, 0, 0, sn, 0, c, 0, eye[1] + c * s[1] + sn * s[2], eye[2] - interior.EYE, eye[3] - sn * s[1] + c * s[2], 1 }
    drawn = drawn + draw_one(cache, d, i, place, { kind = "stand", t = now + k, now = now }, viewer)
  end
  return drawn
end

return aboard

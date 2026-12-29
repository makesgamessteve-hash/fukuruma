-- jump-ship-interior spec (add-keel-line): the Jump Ship's hull-true interior. Its decks: every room inside the hull,
-- every lift with one back, every deck reached from the keel deck, every tram line a round of its stops, a platform for
-- each bay, the seat in the Crown; rides and lifts that take their time, the same every time; the visor's way aboard,
-- the stations' cues, and old saves settled on the floor.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local jsi = require("dolls.jump_ship_interior")

local L = 220000 -- (the hull's unit)

local function carried(s) -- until the boarding lift stops
  for _ = 1, 60 * 60 do if s.walk.lift then sim.step(game) end end
  assert(not s.walk.lift, "the lift arrives")
end

return {
  ["every room of every deck lies inside the hull, and every tram line is a round of its stops"] = function()
    local function inside(r, l)
      local o = l.origin or { 0, 0 }
      local x0, x1, z0, z1, y = r.x0 + o[1], r.x1 + o[1], r.z0 + o[2], r.z1 + o[2], l.level
      if l.deck == jsi.CROWN then -- the Crown at the tower top's aft edge: its aft half and the balcony out over the back face
        local over = jsi.CROWN_AT.r + jsi.BALCONY.d
        return math.abs(x0) <= 0.02 * L and math.abs(x1) <= 0.02 * L and z0 >= 0.4425 * L - over and z1 <= 0.4875 * L and math.abs(y - 0.14 * L) < 1
      end
      if l.deck == jsi.HANGAR then -- the Drop Ship's bay under the tower
        return x0 >= -0.035 * L and x1 <= 0.035 * L and z0 >= 0.44 * L and z1 <= 0.5 * L
      end
      if l.deck > 24 then -- a platform: in its bay's width, between the keel plate and the station
        return math.abs(y) > 88 and math.abs(y) < 0.1 * L and math.abs(x0) <= 0.102 * L and math.abs(x1) <= 0.102 * L
      end
      -- the keel deck and the districts: inside the keel plate (176 m thick), within the frames' reach, between the ends
      return y > -88 and y < 88 and math.abs(x0) <= 27500 and math.abs(x1) <= 27500 and z0 >= -0.42 * L and z1 <= 0.5 * L
    end
    local rooms = 0
    for _, n in ipairs(interior.layout("jump_ship").decks) do
      local l = interior.deck("jump_ship", n)
      for _, r in ipairs(l.rooms) do
        assert(inside(r, l), "deck " .. n .. ": " .. r.name .. " inside the hull")
        rooms = rooms + 1
      end
      local lines = {}
      for _, f in ipairs(l.fixtures) do
        if f[1] == "tram" then lines[f.line] = (lines[f.line] or 0) + 1 end
      end
      for line, count in pairs(lines) do -- (next stop after next stop: round all of them and back)
        local first
        for _, f in ipairs(l.fixtures) do if f[1] == "tram" and f.line == line and not first then first = f end end
        local at, seen = first, 0
        repeat at, seen = interior.next_stop(l, at), seen + 1 until at == first or seen > count
        assert(count >= 2 and seen == count, line .. ": a round of its " .. count .. " stops")
      end
    end
    assert(rooms > 600, "the whole ship: " .. rooms .. " rooms")
  end,
  ["a ride is the same every time: the same ticks, the same place, the same world"] = function()
    local function run()
      sim.reset()
      actions.reset()
      game.init()
      sim.step(game)
      local ship
      for _, d in ipairs(chain.state().dolls) do if d.kind == "jump_ship" then ship = d end end
      local s = chain.state()
      s.at = ship.id
      local bow
      for _, f in ipairs(interior.layout("jump_ship").fixtures) do if f[1] == "tram" and f.stop == "Bow" then bow = f end end
      s.walk = { doll = ship.id, x = bow[2], z = bow[3] + 1 }
      sim.send("use", {})
      sim.step(game)
      sim.send("choose", { option = 1 }) -- (seven stops: where to; the first, the next stop)
      local ticks = 0
      repeat sim.step(game) ticks = ticks + 1 until not s.walk.ride or ticks > 60 * 300
      local out = { ticks, s.walk.x, s.walk.z, sim.hash() }
      s.walk = nil
      return out
    end
    local a, b = run(), run()
    for k = 1, 4 do assert(a[k] == b[k], "the same " .. k .. ": " .. tostring(a[k]) .. " and " .. tostring(b[k])) end
  end,
  ["the Jump Ship's decks: lifts both ways, every deck reached, a platform for each bay, the seat in the Crown"] = function()
    local jsi = require("dolls.jump_ship_interior")
    local open = function() return true end
    local main = interior.layout("jump_ship")
    assert(main.hull_true and main.deck == 1 and interior.free(main, main.spawn[1], main.spawn[2], open))
    local reached, todo, platforms = { [1] = true }, { 1 }, {}
    while #todo > 0 do
      local n = table.remove(todo)
      local l = interior.deck("jump_ship", n)
      assert(l.hull_true and l.level and l.name, "deck " .. n)
      for _, f in ipairs(l.fixtures) do
        if f[1] == "lift" then
          local back
          for _, g in ipairs(interior.deck("jump_ship", f.to).fixtures) do if g[1] == "lift" and g.to == n then back = g end end
          assert(back, "deck " .. n .. ": its lift to deck " .. f.to .. " has one back")
          local there = interior.deck("jump_ship", f.to)
          assert(interior.free(there, back[2] - (back[2] > 0 and 1.2 or -1.2), back[3], open), "out beside it on deck " .. f.to)
          if not reached[f.to] then reached[f.to] = true todo[#todo + 1] = f.to end
        end
        if f[1] == "ramp" and f.bay then platforms[f.bay] = l end
        if f[1] == "tram" or f[1] == "seat" or f[1] == "exit" or f[1] == "ramp" then -- (what one walks to)
          assert(interior.free(l, f[2], f[3], open), "deck " .. n .. ": " .. f[1] .. " is free")
        end
      end
    end
    for _, n in ipairs(main.decks) do assert(reached[n], "deck " .. n .. " is reached from the keel deck") end
    for i = 1, 20 do -- each bay: its platform just under (or over) its station, inside the bay's width
      local b, l = jsi.bay(i), platforms[i]
      assert(l, "bay " .. i .. " has a platform")
      local r = l.rooms[1]
      assert(r.x0 > b.x - 11000 and r.x1 < b.x + 11000 and r.z0 > b.z - 16000 and r.z1 < b.z + 16000, "under its station " .. i)
      if b.up then assert(l.level + 6 < b.y - 10400 and l.level > b.y - 10600, "just below its folded rings")
      else assert(l.level > b.y + 10400 and l.level < b.y + 10600, "just over them") end
    end
    for _, r in ipairs(main.rooms) do -- the keel deck inside the hull: within the frames' reach, between the ends
      assert(math.abs(r.x0) <= 27500 and math.abs(r.x1) <= 27500 and r.z0 >= -92400 and r.z1 <= 110000, r.name)
    end
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local ship
    for _, d in ipairs(chain.state().dolls) do if d.kind == "jump_ship" then ship = d end end
    local crown = interior.deck("jump_ship", jsi.CROWN)
    local seat, eye = chain.seat(ship), chain.frame_point(chain.interior_frame(ship, nil, jsi.CROWN), crown.seat[1], require("dolls.cockpit").EYE, crown.seat[2])
    for k = 1, 3 do assert(math.abs(seat[k] - eye[k]) < 0.1, "the Crown's seat is the hull's seat: " .. k) end
    -- on a platform: the station's status, up x, and back down onto the platform
    local s = chain.state()
    s.at = ship.id
    local p = platforms[1]
    local ramp
    for _, f in ipairs(p.fixtures) do if f[1] == "ramp" then ramp = f end end
    s.walk = { doll = ship.id, deck = p.deck, x = ramp[2], z = ramp[3] }
    assert(chain.use_hint() == "BOARD THE SPACE STATION", tostring(chain.use_hint()))
    sim.send("use", {})
    sim.step(game)
    carried(s)
    assert(s.walk.docked == "space_station" and s.walk.deck == p.deck, "inside it, the platform's deck kept")
    local f = chain.interior_frame(ship, "space_station", p.deck)
    assert(math.abs(f.y - chain.interior_frame(ship, nil, p.deck).y - ramp.gate) < 1e-6, "its rooms at the top of the lift")
    s.walk.x, s.walk.z = interior.layout("space_station").spawn[1], interior.layout("space_station").spawn[2]
    sim.send("use", {})
    sim.step(game)
    carried(s)
    assert(not s.walk.docked and s.walk.deck == p.deck and math.abs(s.walk.z - ramp[3]) < 3, "back on the platform")
    local status
    for _, g in ipairs(p.fixtures) do if g[1] == "status" then status = g end end
    s.walk.x, s.walk.z = status[2], status[3]
    assert(chain.use_hint() == "STATION 1: FOLDED, READY TO DEPLOY", tostring(chain.use_hint()))
    local held = ship.hold.space_station
    ship.hold.space_station = 0
    assert(chain.use_hint() == "STATION 1: DEPLOYED, ITS CRADLE EMPTY")
    s.walk.x, s.walk.z = ramp[2], ramp[3]
    assert(chain.use_hint() == nil, "an empty cradle: nothing to board")
    ship.hold.space_station = held
    -- docked at Harbour: its rooms stand where Harbour draws it, each deck at its level
    local harbour = { id = 77, kind = "harbour", x = 10, y = 20, z = 30, yaw = 0.3, hold = {} } -- (where it stands is all the frame needs)
    local a, b = chain.interior_frame(harbour, "jump_ship", jsi.CROWN), chain.interior_frame(harbour, "jump_ship")
    assert(math.abs((a.y - b.y) - (crown.level - main.level)) < 1e-6, "the Crown over the keel deck by its height")
    s.walk = nil
  end,
  ["every lift has its car, lit doorway towards the room, and the hangars' boarding lifts are drawn"] = function()
    local function count(t, test)
      local n, glow = 0, 0
      for i = 1, #t.rooms do
        for _, p in ipairs(interior.fixture_parts(t, i)) do
          if test(p) then n = n + 1 if p.glow then glow = glow + 1 end end
        end
      end
      return n, glow
    end
    local keel = interior.deck("jump_ship", jsi.KEEL)
    local lifts = 0
    for _, f in ipairs(keel.fixtures) do if f[1] == "lift" then lifts = lifts + 1 end end
    local n, glow = count(keel, function(p) return p[1] == "box" end)
    assert(n == lifts * 9 and glow == lifts * 3, "a car of nine parts at each of the keel deck's " .. lifts .. " lifts: " .. n)
    local _, ramp_glow = count(interior.deck("jump_ship", jsi.HANGAR), function(p) return p[1] == "strut" end)
    assert(ramp_glow == 4, "the Drop Ship's boarding lift, its rails lit")
    assert(count(interior.layout("harbour"), function(p) return p[1] == "strut" end) == 8, "Harbour's boarding lift up into the Jump Ship")
    assert(count(interior.layout("walker"), function() return true end) == 0, "a doll's own lift rooms keep their catalog's car")
    assert(count(interior.deck("jump_ship", jsi.district(7, 1)), function() return true end) == 0, "as do the districts' lift rooms")
  end,
  ["structure at human steps: ribs and stripes along the keel line, columns, fountains and signs, a colour per stop"] = function()
    local keel = interior.deck("jump_ship", jsi.KEEL)
    local tube, gallery, hall
    for _, r in ipairs(keel.rooms) do
      if r.name == "keel line" and not tube then tube = r
      elseif r.name == "gallery" and not gallery then gallery = r
      elseif r.name == "frame 3 concourse" then hall = r end
    end
    local function n(parts, test) local c = 0 for _, p in ipairs(parts) do if test(p) then c = c + 1 end end return c end
    local parts = jsi.structure(tube)
    local len = tube.z1 - tube.z0
    assert(math.abs(n(parts, function(p) return p.glow and p.size[2] == 0.05 end) - len / 50) <= 1, "a lamp every 50 m")
    assert(math.abs(n(parts, function(p) return p.at[2] == 0.012 end) - len / 5) <= 1, "a stripe every 5 m")
    assert(n(jsi.structure(gallery), function(p) return p.size[2] == 8 end) >= 2 * math.floor((gallery.x1 - gallery.x0) / 25), "columns every 25 m")
    local hp = jsi.structure(hall)
    assert(n(hp, function(p) return p[1] == "lathe" end) == 6 and n(hp, function(p) return p.size and p.size[1] == 16 end) == 2, "two fountains, two boards")
    local signs = jsi.signs(hall)
    assert(#signs == 2 and signs[1][4][1] == "FRAME 3" and signs[1][4][2] == "BOW 99.0 KM   STERN 84.7 KM", signs[1][4][2])
    assert(jsi.colour_at(jsi.STOPS[4].z + 10000) == jsi.COLOURS[4] and jsi.colour_at(1e9) == jsi.COLOURS[7], "each stop its colour")
    assert(#jsi.structure({ name = "the Crown" }) == 0, "the other rooms as they were")
    assert(not interior.free(keel, 22.5, jsi.STOPS[4].z + 12.5, function() return true end) and not interior.free(keel, 20, jsi.STOPS[4].z + 30, function() return true end),
      "the columns and fountains are walked round")
    assert(chain.ride_readout(nil) == nil and chain.ride_readout({ x = 0, z = 0 }) == nil, "on foot: no readout")
    assert(chain.ride_readout({ x = 0, z = 0, ride = { 0, 2500, v = 412.4, stop = "Frame 4" } }) == "412 M/S   2.5 KM TO FRAME 4")
    assert(chain.ride_readout({ x = 0, z = 0, lift = { v = 3, D = 800, d = 200 } }) == "3 M/S   600 M TO GO")
  end,
  ["rides and lifts take their time: 1 g up to speed and down again, the hand resting until they stop"] = function()
    local jsi = require("dolls.jump_ship_interior")
    -- the keel line's profile: about five minutes from the Stern to the Bow (the longest ride), never above 1 km/s
    local v, x, t, top = 0, 0, 0, 0
    local D = jsi.STOPS[7].z - jsi.STOPS[1].z
    repeat
      v = chain.pace(v, D - x, jsi.KEEL_LINE.accel, jsi.KEEL_LINE.top, 1 / 60)
      x, t, top = math.min(D, x + v / 60), t + 1 / 60, math.max(top, v)
    until x >= D
    assert(t > 250 and t < 320 and top <= 1000, "stern to bow: " .. t .. " s")
    assert(select(2, chain.lift_profile(15)) == 3 and select(2, chain.lift_profile(20000)) == 400, "a deck's step slowly, a long shaft fast")
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local ship
    for _, d in ipairs(chain.state().dolls) do if d.kind == "jump_ship" then ship = d end end
    local s = chain.state()
    s.at = ship.id
    local lift
    for _, f in ipairs(interior.layout("jump_ship").fixtures) do if f[1] == "lift" and f.to == jsi.CROWN then lift = f end end
    s.walk = { doll = ship.id, x = lift[2], z = lift[3] + 1 }
    local heard = {}
    for _, e in ipairs({ "lift", "lift_stop" }) do sim.listen(e, function() heard[e] = (heard[e] or 0) + 1 end) end
    sim.send("use", {})
    sim.step(game)
    local w = s.walk
    assert(w.lift and w.deck == nil and chain.use_hint() == "IN THE LIFT: 0.0 KM" and heard.lift == 1, "riding up: " .. chain.use_hint())
    local path = chain.lift_path(ship, w) -- (the express lift: level through the Bow's front wall, then straight up its shaft)
    assert(#path == 4 and math.abs(path[2][2] - path[1][2]) < 1e-6 and math.abs(path[3][1] - path[2][1]) < 1e-6
      and math.abs(path[3][3] - path[2][3]) < 1e-6 and path[3][2] > path[2][2] + 30000, "level, then straight up")
    assert(#require("tram").shaft(path, path[1]) == 3, "the shaft round the rider: whole pieces from the car on")
    local before = chain.walk_eye(ship, w)
    for _ = 1, 600 do sim.step(game) end
    local mid = chain.walk_eye(ship, w)
    assert(w.lift and math.abs(mid[3] - before[3]) > 100, "on the way, the eye between the decks")
    for _ = 1, 1800 do sim.step(game) end
    assert(chain.use_hint():match("^IN THE LIFT: %d+%.%d KM$") and chain.walk_eye(ship, w)[2] > before[2] + 1000, "up the shaft: " .. chain.use_hint())
    sim.send("use", {})
    sim.step(game)
    assert(w.lift and w.lift.to == jsi.CROWN, "the hand rests in a lift")
    local ticks = 0
    repeat sim.step(game) ticks = ticks + 1 until not w.lift or ticks > 60 * 300
    local secs = ticks / 60 + 41
    assert(w.deck == jsi.CROWN and heard.lift_stop == 1 and secs > 60 and secs < 150, "up in the Crown after " .. secs .. " s")
    local eye = chain.walk_eye(ship, w)
    assert(math.abs(eye[2] - (ship.y - 0.05 + jsi.CROWN_AT.y + interior.EYE)) < 1e-6, "at the Crown's floor")
    s.walk = nil
  end,
  ["aboard, the visor leads to the Crown's seat (or down to the boarding lift), the cues show which stations are out, and an old save's walk is put on the floor"] = function()
    local jsi = require("dolls.jump_ship_interior")
    local tram = require("tram")
    local function way(deck, x, z, docked, contract)
      local w = { doll = 1, deck = deck, x = x, z = z, docked = docked }
      local l = interior.deck("jump_ship", deck)
      local p = tram.waypoint(l, w, "jump_ship", contract)
      return p and p[3], p
    end
    local job = { name = "x" }
    assert(way(jsi.district(4, 2), 0, 3, nil, job) == "LIFT", "on a district deck: up")
    assert(way(nil, 3000, jsi.STOPS[4].z, nil, job) == "TRAM", "out in a gallery: its tram")
    assert(way(nil, 0, jsi.STOPS[4].z, nil, job) == "KEEL LINE", "at a frame's concourse: the keel line")
    assert(way(nil, 0, jsi.STOPS[7].z + 40, nil, job) == "CROWN LIFT", "at the Bow: the Crown's lift")
    assert(way(jsi.CROWN, 0, jsi.CROWN_AT.z - 60, nil, job) == "SEAT", "in the Crown: the seat")
    assert(way(nil, 0, jsi.STOPS[7].z + 40, "jump_ship", nil) == "LIFT", "docked, no contract: the boarding lift down")
    assert(way(jsi.CROWN, 0, jsi.CROWN_AT.z - 60, "jump_ship", { complete = true }) == "LIFT", "a contract done: down again")
    assert(way(nil, 0, jsi.STOPS[7].z + 40, "jump_ship", job) == "CROWN LIFT", "docked with a contract: up to the seat")
    assert(tram.waypoint(interior.layout("jump_ship"), { x = 0, z = 0, ride = { 0, 0, 0 } }, "jump_ship", job) == nil, "not while riding")
    local cues = jsi.cues(interior.layout("jump_ship"), 19)
    local out = 0
    for _, c in ipairs(cues) do if not c[4] then out = out + 1 end end
    assert(#cues == 20 and out == 1, "a lamp at every collar; station 20 is out")
    local p = jsi.cues(interior.deck("jump_ship", jsi.platform(3)), 2)
    assert(#p == 1 and p[1][4] == false, "the platform's screen: its station is out")
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local ship
    for _, d in ipairs(chain.state().dolls) do if d.kind == "jump_ship" then ship = d end end
    local s = chain.state()
    s.at, s.walk = ship.id, { doll = ship.id, deck = 17, x = 0.5, z = 9999 } -- (an old save: a deck of the old layout, in a wall)
    chain.settle_walk()
    local l = chain.walk_layout(s.walk)
    assert(s.walk.x == l.spawn[1] and s.walk.z == l.spawn[2], "on the deck's floor again")
    s.walk = { doll = ship.id, deck = 60, x = 500, z = 1 }
    chain.settle_walk()
    assert(s.walk.deck == nil and s.walk.z == interior.layout("jump_ship").spawn[2], "a deck that is gone: the keel deck's spawn")
    local x, z = s.walk.x, s.walk.z
    chain.settle_walk()
    assert(s.walk.x == x and s.walk.z == z, "a walk on the floor stays")
    s.walk = nil
    chain.settle_walk()
  end,
}

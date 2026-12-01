-- jump-ship-interior spec, phase 1 (add-keel-line): hulls are wound outwards, so one can be drawn from inside with its
-- back faces culled; hull-true interiors sit in their doll's own frame, and the doll's hull is drawn around them.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local hull = require("dolls.hull")
local chain = require("chain")
local interior = require("interior")

-- Six times the signed volume of a triangle mesh about point o: positive for a closed mesh wound outwards, the same
-- about every point.
local function volume(mesh, o)
  local P, I, v = mesh.positions, mesh.indices, 0
  for t = 1, #I, 3 do
    local a, b, c = (I[t] - 1) * 3, (I[t + 1] - 1) * 3, (I[t + 2] - 1) * 3
    local ax, ay, az = P[a + 1] - o[1], P[a + 2] - o[2], P[a + 3] - o[3]
    local bx, by, bz = P[b + 1] - o[1], P[b + 2] - o[2], P[b + 3] - o[3]
    local cx, cy, cz = P[c + 1] - o[1], P[c + 2] - o[2], P[c + 3] - o[3]
    v = v + ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
  end
  return v
end

return {
  ["every hull part is closed and wound outwards (lathes, tori and caps on every axis)"] = function()
    local checked = 0
    for _, def in ipairs(dolls.list) do
      for i, part in ipairs(def.hull) do
        local m = hull.build({ part }, 1, part.glow and "glow" or nil)
        local v0, v1 = volume(m, { 0, 0, 0 }), volume(m, { 3, -2, 5 })
        assert(v0 > 0, def.id .. " part " .. i .. " (" .. part[1] .. ") wound inwards: " .. v0)
        assert(math.abs(v0 - v1) <= 1e-6 * math.max(1, math.abs(v0)), def.id .. " part " .. i .. " (" .. part[1] .. ") is open")
        checked = checked + 1
      end
    end
    assert(checked > 150)
  end,
  ["a hull-true interior sits in its doll's frame, and the doll is drawn around it with back faces culled"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local own = { deck = function(n)
      return { free = { { x0 = -5, z0 = -5, x1 = 5, z1 = 5 } }, doors = {}, fixtures = {}, rooms = {}, spawn = { 0, 0 },
        seat = { 0, 4 }, length = 10, deck = n, kind = "test_hull", hull_true = true, level = n == 1 and 70 or 55 }
    end }
    dolls.register({ id = "test_hull", size_m = 1000, place = "orbit", interior = own,
      hull = { { "box", at = { 0, 0, 0 }, size = { 0.5, 0.2, 1 } } } })
    local d = { id = 999, kind = "test_hull", x = 100, y = 2000, z = -300, yaw = 0.5, hold = {} }
    local list = chain.state().dolls
    list[#list + 1] = d
    local f = chain.interior_frame(d, nil, 2)
    local p = chain.frame_point(f, 3, 1.65, -4)
    local m = chain.matrix(d, -0.05)
    local want = { m[1] * 3 + m[9] * -4 + m[13], 55 + 1.65 + m[14], m[3] * 3 + m[11] * -4 + m[15] }
    for k = 1, 3 do assert(math.abs(p[k] - want[k]) < 1e-6, "on the hull's own axes, at the deck's level: " .. k) end
    local draw, drawn = fk.gfx.draw, {}
    fk.gfx.draw = function(mesh, matrix, opts) drawn[#drawn + 1] = opts return draw(mesh, matrix, opts) end
    local function culled()
      drawn = {}
      chain.draw({}, { d.x, d.y + 70, d.z }, 0)
      local n = 0
      for _, o in ipairs(drawn) do if o.cull then n = n + 1 end end
      return n
    end
    assert(culled() == 0, "from outside: drawn as ever")
    chain.state().walk = { doll = d.id, x = 0, z = 0 }
    assert(culled() >= 2, "from inside: its hull, culled, in the planetary and the local slice")
    chain.state().walk = nil
    local at = chain.state().at
    dolls.by_id.test_hull.seat_within = true
    chain.state().at = d.id
    assert(culled() >= 2, "seated, a seat within the hull: culled as well")
    chain.state().at = at
    fk.gfx.draw = draw
    table.remove(list)
    table.remove(dolls.list)
    dolls.by_id.test_hull = nil
    assert(interior.layout("jump_ship").hull_true, "the Jump Ship's interior is hull-true")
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
    -- on a platform: the station's status, up its ramp into it, and back down onto the platform
    local s = chain.state()
    s.at = ship.id
    local p = platforms[1]
    local ramp
    for _, f in ipairs(p.fixtures) do if f[1] == "ramp" then ramp = f end end
    s.walk = { doll = ship.id, deck = p.deck, x = ramp[2], z = ramp[3] }
    assert(chain.use_hint() == "BOARD THE SPACE STATION", tostring(chain.use_hint()))
    sim.send("use", {})
    sim.step(game)
    assert(s.walk.docked == "space_station" and s.walk.deck == p.deck, "inside it, the platform's deck kept")
    local f = chain.interior_frame(ship, "space_station", p.deck)
    assert(math.abs(f.y - chain.interior_frame(ship, nil, p.deck).y) < 1e-6, "its rooms at the platform's level")
    s.walk.x, s.walk.z = interior.layout("space_station").spawn[1], interior.layout("space_station").spawn[2]
    sim.send("use", {})
    sim.step(game)
    assert(not s.walk.docked and s.walk.deck == p.deck and math.abs(s.walk.z - (ramp[3] + 1.5)) < 1e-9, "back on the platform")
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
    assert(w.lift and w.deck == nil and chain.use_hint() == "IN THE LIFT" and heard.lift == 1, "riding up")
    local before = chain.walk_eye(ship, w)
    for _ = 1, 600 do sim.step(game) end
    local mid = chain.walk_eye(ship, w)
    assert(w.lift and mid[2] > before[2] + 100, "on the way up, the eye between the decks")
    sim.send("use", {})
    sim.step(game)
    assert(w.lift and w.lift.to == jsi.CROWN, "the hand rests in a lift")
    local ticks = 0
    repeat sim.step(game) ticks = ticks + 1 until not w.lift or ticks > 60 * 300
    local secs = ticks / 60 + 11
    assert(w.deck == jsi.CROWN and heard.lift_stop == 1 and secs > 40 and secs < 120, "up in the Crown after " .. secs .. " s")
    local eye = chain.walk_eye(ship, w)
    assert(math.abs(eye[2] - (ship.y - 0.05 + jsi.CROWN_AT.y + interior.EYE)) < 1e-6, "at the Crown's floor")
    s.walk = nil
  end,
  ["aboard, the visor leads to the Crown's seat (or down to the ramp), the cues show which stations are out, and an old save's walk is put on the floor"] = function()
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
    assert(way(nil, 0, jsi.STOPS[7].z + 40, "jump_ship", nil) == "RAMP", "docked, no contract: down the ramp")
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

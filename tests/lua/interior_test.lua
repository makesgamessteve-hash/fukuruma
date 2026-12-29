-- interior.lua and chain.lua's walking (vessel-interiors spec): layouts, walking, doors and the use command.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local chain = require("chain")
local interior = require("interior")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function step(n)
  for _ = 1, n or 1 do sim.step(game) end
end

local function find(kind)
  for _, d in ipairs(chain.state().dolls) do
    if d.kind == kind then return d end
  end
end

local function fixture(layout, name, kind)
  for _, f in ipairs(layout.fixtures) do
    if f[1] == name and (not kind or f.kind == kind) then return f end
  end
end

local function use()
  sim.send("use", {})
  step()
end

local open = function() return true end

local function carried(each) -- until the lift stops; returns how many ticks it took
  for i = 0, 60 * 60 do
    if not chain.walking().lift then return i end
    if each then each(i) end
    sim.step(game)
  end
  error("the lift never stops")
end

return {
  ["every doll has rooms: a corridor, its bridge seat, side rooms and a hangar per carried kind"] = function()
    for _, def in ipairs(dolls.list) do
      local l = interior.layout(def.id)
      assert(interior.layout(def.id) == l, "built once")
      local function has(name, of) -- the fixture and its deck's layout (a hull-true doll's: on whichever deck it is)
        local f, n = interior.find(def.id, name, of)
        return f, interior.deck(def.id, n)
      end
      assert((def.concourse or has("seat")) and has("exit"), def.id) -- (Harbour: a concourse, no seat)
      assert(interior.free(l, l.spawn[1], l.spawn[2], open), def.id .. ": the spawn is free")
      if not def.concourse then
        local seat, at = has("seat")
        assert(interior.free(at, seat[2], seat[3], open), def.id .. ": the seat is free")
      end
      for k in pairs(def.carries) do
        if k ~= "exosuit" then
          local r, at = has("ramp", k)
          assert(r and interior.free(at, r[2], r[3], open), def.id .. ": a free boarding lift to " .. k)
        end
      end
      assert((has("suit") ~= nil) == (def.carries.exosuit ~= nil), def.id .. ": a suit bay where the suit is carried")
      local mesh = interior.mesh(l, function() return true end)
      assert(#mesh.indices > 0 and #mesh.positions == #mesh.colors and #mesh.indices % 6 == 0)
    end
    assert(interior.find("jump_ship", "clone"), "the Jump Ship's clone bay")
  end,
  ["walking slides along walls and stops at shut doors"] = function()
    local l = interior.layout("walker")
    local w = { x = 0, z = 1 }
    interior.move(l, w, 5, 0, open)
    assert(w.x == 0 and w.z == 1, "a wall stops a step that would leave the corridor")
    interior.move(l, w, 5, 0.5, open)
    assert(w.x == 0 and w.z == 1.5, "the step slides along the wall")
    local suit = fixture(l, "suit")
    w = { x = 1.1, z = suit[3] }
    interior.move(l, w, 0.5, 0, function() return false end)
    assert(w.x == 1.1, "a shut door stops it")
    interior.move(l, w, 0.5, 0, open)
    assert(w.x == 1.6, "into the open doorway")
    local near = interior.near(l, 1.6, suit[3], false)
    assert(near[1] == "door" and near.name == "suit bay")
    assert(interior.near(l, 0, 1, false) == nil, "the exit is only in a docked doll")
    assert(interior.near(l, 0, 1, true)[1] == "exit")
  end,
  ["the Commander goes in through the suit bay, walks, uses a door and takes the controls"] = function()
    start()
    assert(chain.use_hint() == "ENTER THE EXPLORATION WALKER")
    local walker = find("walker")
    use()
    local w = chain.walking()
    assert(w and w.doll == walker.id and chain.current() == walker and walker.hold.exosuit == 1, "in, the suit in the hold")
    assert(not chain.on_foot() and find("exosuit") == nil)
    sim.send("move", { x = -2.6, z = 0, fx = -1, fz = 0 })
    step(30)
    assert(w.x < 5.2 and w.wx < 0, "walking as a human")
    sim.send("move", { x = 0, z = 0, fx = -1, fz = 0 })
    step()
    local l = interior.layout("walker")
    local bay = fixture(l, "suit")
    w.x, w.z = 1.6, bay[3] -- in the doorway
    assert(chain.use_hint() == "CLOSE THE SUIT BAY DOOR")
    use()
    assert(chain.door_open("walker")("suit bay"), "a door does not shut on the Commander")
    w.x = 2.3
    use()
    assert(not chain.door_open("walker")("suit bay") and chain.use_hint() == "OPEN THE SUIT BAY DOOR")
    local snap = sim.snapshot()
    use()
    assert(chain.door_open("walker")("suit bay"))
    sim.restore(snap)
    assert(not chain.door_open("walker")("suit bay"), "the doors are saved")
    walker = find("walker")
    w = chain.walking()
    local seat = fixture(l, "seat")
    w.x, w.z = seat[2], seat[3]
    assert(chain.use_hint() == "TAKE THE CONTROLS")
    local f = chain.interior_frame(walker)
    local p = chain.frame_point(f, l.seat[1], require("dolls.cockpit").EYE, l.seat[2])
    local s = chain.seat(walker)
    assert(math.abs(p[1] - s[1]) < 1e-6 and math.abs(p[2] - s[2]) < 1e-6 and math.abs(p[3] - s[3]) < 1e-6,
      "the bridge seat is the doll's seat")
    assert(chain.frame_matrix(f)[13] == f.x)
    use()
    assert(chain.walking() == nil and chain.current() == walker and chain.use_hint() == "STAND UP")
    use()
    assert(chain.walking(), "up again")
    w = chain.walking()
    w.x, w.z = bay[2], bay[3]
    assert(chain.use_hint() == "SUIT UP AND GO OUT")
    use()
    assert(chain.on_foot() and chain.current().kind == "exosuit" and (walker.hold.exosuit or 0) == 0, "out in the suit")
    chain.state().walk = { doll = walker.id, x = 0, z = 0.5 }
    assert(chain.use_hint() == nil, "nothing in reach")
    use()
    assert(chain.walking().x == 0, "and the hand does nothing")
  end,
  ["the keel line and a gallery's tram carry the Commander from stop to stop, each on its own line"] = function()
    start()
    local ship = find("jump_ship")
    chain.state().at = ship.id
    local l = interior.layout("jump_ship")
    local keel, gallery = {}, {}
    for _, f in ipairs(l.fixtures) do
      if f[1] == "tram" and f.line == "keel" then keel[#keel + 1] = f end
      if f[1] == "tram" and f.line == "Frame 3 starboard" then gallery[#gallery + 1] = f end
    end
    assert(#keel == 7 and interior.next_stop(l, keel[7]) == keel[1] and interior.next_stop(l, keel[1]) == keel[2])
    assert(#gallery == 3 and interior.next_stop(l, gallery[1]) == gallery[2] and interior.next_stop(l, gallery[3]) == gallery[1])
    chain.state().walk = { doll = ship.id, x = keel[1][2], z = keel[1][3] + 1 }
    local w = chain.walking()
    assert(keel[1].stop == "Bow" and chain.use_hint() == "TAKE THE TRAM", tostring(chain.use_hint()))
    local function ride(to, option)
      use()
      local o = require("dialogue").open()
      assert(o and o.tree == "tram" and not chain.walking().ride, "where to: a stop chosen first")
      sim.send("choose", { option = option or 1 })
      step()
      w = chain.walking()
      assert(w.ride and (chain.use_hint() == nil or chain.use_hint() == "ON THE TRAM"), "riding")
      local ticks = 0
      repeat step() ticks = ticks + 1 until not w.ride or ticks > 60 * 600
      assert(not w.ride and w.x == to[2] and w.z == to[3] + 1.5, "off at " .. to.stop)
      return ticks / 60
    end
    local t = ride(keel[2])
    assert(t > 100 and t < 130, "about two minutes from the Bow to Frame 5 at 1 g: " .. t)
    w.x, w.z = gallery[1][2], gallery[1][3] + 1
    assert(chain.use_hint() == "TAKE THE TRAM", tostring(chain.use_hint()))
    ride(gallery[3], 2) -- straight to the end lounge at the frame ring, past the collar
    ride(gallery[1]) -- and back to the concourse
    local dialogue = require("dialogue")
    w.x, w.z = keel[1][2], keel[1][3] + 1
    use()
    assert(#dialogue.options() == 4 and dialogue.options()[4][1] == "More stops")
    sim.send("choose", { option = 4 })
    step()
    assert(dialogue.options()[3][1] == "Stern" and dialogue.options()[4][1] == "Stay here")
    sim.send("choose", { option = 4 })
    step()
    assert(not dialogue.open() and not w.ride, "stayed")
    local r = { 0, 0, 0 }
    w.ride = r
    use()
    assert(w.ride == r, "the hand does nothing on the tram")
  end,
  ["a boarding lift up into a docked doll, down again, and out at its controls"] = function()
    start()
    local ship = find("space_station")
    ship.hold.drop_ship = 1
    chain.state().at = ship.id
    use()
    local w = chain.walking()
    local l = interior.layout("space_station")
    local ramp = fixture(l, "ramp", "drop_ship")
    w.x, w.z = ramp[2], ramp[3]
    assert(chain.use_hint() == "BOARD THE DROP SHIP")
    use()
    local up = carried(function(k) assert(not chain.walking().docked, "not aboard before the lift is up") end)
    assert(up > 60 * 5 and up <= 60 * 20, "a ride of seconds: " .. up / 60)
    w = chain.walking()
    assert(w.docked == "drop_ship" and chain.walk_kind() == "drop_ship", "inside the docked Drop Ship")
    local f, g = chain.interior_frame(ship, "drop_ship"), chain.interior_frame(ship)
    assert(f.x ~= g.x or f.z ~= g.z, "its rooms stand in the hangar")
    assert(chain.use_hint() == "LIFT DOWN TO THE HANGAR")
    use()
    w = chain.walking()
    assert(w.docked == nil and w.lift, "the lift, in the hangar")
    carried()
    assert(math.abs(w.x - ramp[2]) < 3 and math.abs(w.z - ramp[3]) < 3, "down on its floor, beside the lift")
    w.x, w.z = ramp[2], ramp[3]
    use()
    carried()
    w = chain.walking()
    local seat = fixture(interior.layout("drop_ship"), "seat")
    w.x, w.z = seat[2], seat[3]
    assert(chain.use_hint() == "LAUNCH THE DROP SHIP")
    use()
    assert(chain.walking() == nil and chain.current().kind == "drop_ship" and ship.hold.drop_ship == 0,
      "launched, at its controls")
    chain.state().at, chain.state().walk = ship.id, { doll = ship.id, x = ramp[2], z = ramp[3] }
    assert(chain.use_hint() == nil, "an empty hangar has nothing to board")
  end,
}

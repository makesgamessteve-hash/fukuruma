-- living.lua, interior.plan and interior.stream (living-interiors and room-streaming specs): the rooms every doll
-- has, what their fixtures do, needs, wear and crops, and rooms built and let go around the Commander.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local chain = require("chain")
local interior = require("interior")
local living = require("living")
local survival = require("survival")
local economy = require("economy")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function step(n)
  for _ = 1, n or 1 do sim.step(game) end
end

local function types(kind) -- (on every deck of a hull-true doll)
  local out = {}
  for _, n in ipairs(interior.layout(kind).decks or { 1 }) do
    for _, r in ipairs(interior.deck(kind, n).rooms) do
      if r.type then out[r.type] = (out[r.type] or 0) + 1 end
    end
  end
  return out
end

-- Walks the Commander (aboard the Walker, standing on its bridge) to the fixture of kind name and uses it.
local function use_at(name)
  local w = chain.state().walk
  for _, f in ipairs(interior.layout(chain.walk_kind(w)).fixtures) do
    if f[1] == name then
      w.x, w.z = f[2], f[3]
      local hint = chain.use_hint()
      sim.send("use", {})
      step()
      return hint
    end
  end
  error("no " .. name)
end

local function aboard(kind)
  start()
  local d
  for _, o in ipairs(chain.state().dolls) do
    if o.kind == kind then d = o end
  end
  chain.state().at, chain.state().walk = d.id, { doll = d.id, x = 0, z = 1 }
  return d
end

return {
  ["every doll but the Exosuit has what a crew needs; big ones grow food"] = function()
    for _, def in ipairs(dolls.list) do
      local t = types(def.id)
      if def.id ~= "exosuit" then
        for _, need in ipairs({ "galley", "quarters", "bath", "med bay", "engine room", "cargo deck" }) do
          assert(t[need], def.id .. " has a " .. need)
        end
      end
      assert((t.biotope ~= nil) == (def.size_m >= 6000), def.id .. ": a biotope from six kilometres up")
      assert((t["life support"] ~= nil) == (def.size_m >= 1000 and def.id ~= "exosuit"), def.id)
    end
    assert(types("jump_ship").quarters > types("walker").quarters, "more quarters the bigger the doll")
    local l = interior.layout("jump_ship")
    for i = 1, #l.rooms do -- every room builds, with its furniture and lights where it has a type
      local m, g = interior.room_mesh(l, i, function() return false end)
      assert(#m.indices > 0 and #m.positions == #m.colors and #m.indices % 3 == 0, l.rooms[i].name)
      if l.rooms[i].type == "biotope" or l.rooms[i].type == "engine room" then assert(#g.indices > 0, "lights") end
    end
  end,
  ["every room is lit by its own lamps, inside it; the first may cast shadows"] = function()
    local l = interior.layout("jump_ship")
    for i, r in ipairs(l.rooms) do
      local lamps = interior.lights(l, i)
      assert(interior.lights(l, i) == lamps, "made once")
      if r.type or r.name == "corridor" then assert(#lamps > 0 and lamps[1][7], r.name .. " has a key light") end
      for _, lamp in ipairs(lamps) do
        assert(lamp[1] >= r.x0 and lamp[1] <= r.x1 and lamp[3] >= r.z0 and lamp[3] <= r.z1, r.name .. ": a lamp inside")
        local height = interior.room_height(r, require("interior.style").of("jump_ship")) -- (styled rooms differ in height)
        assert(lamp[2] > 0 and lamp[2] <= height - 0.5 and lamp[5] > 0 and lamp[6] > 0, r.name)
      end
    end
    local m = interior.room_mesh(l, 2, function() return false end)
    assert(#m.uvs == #m.positions // 3 * 2, "every vertex says its surface")
  end,
  ["furniture is solid, and every fixture can be reached from free floor"] = function()
    local l = interior.layout("continental_explorer")
    assert(#l.solid > 0)
    local open = function() return true end
    for _, r in ipairs(l.rooms) do
      if r.name == "galley" then -- the table in the middle of the galley
        assert(not interior.free(l, (r.x0 + r.x1) / 2 + r.side * 0.3, (r.z0 + r.z1) / 2, open), "the table")
      end
    end
    for _, f in ipairs(l.fixtures) do
      local reached = false
      for a = 0, 15 do
        local x, z = f[2] + math.cos(a * math.pi / 8) * 1.4, f[3] + math.sin(a * math.pi / 8) * 1.4
        reached = reached or interior.free(l, x, z, open) or interior.free(l, f[2], f[3], open)
      end
      assert(reached, f[1] .. ": reachable")
    end
  end,
  ["big dolls have decks, joined by lifts; doors are kept per deck"] = function()
    assert(interior.decks("walker") == 1 and interior.decks("land_explorer") == 2 and interior.decks("space_station") == 11)
    local rooms = 0
    for n = 1, interior.decks("space_station") do
      local l = interior.deck("space_station", n)
      assert(interior.deck("space_station", n) == l and l.deck == n, "built once")
      rooms = rooms + #l.rooms
      local up, down, names = nil, nil, {}
      for _, f in ipairs(l.fixtures) do
        if f[1] == "lift" then if f.dir < 0 then up = f else down = f end end
      end
      assert(up and down, "deck " .. n .. ": a lift up and down")
      assert(interior.free(l, l.spawn[1], l.spawn[2], function() return true end))
      for _, r in ipairs(l.rooms) do
        if r.type then assert(not names[r.name], "unique names on a deck: " .. r.name) names[r.name] = true end
      end
      if n > 1 then assert(l.theme and not l.seat, "deck " .. n .. " has a theme and no bridge") end
    end
    assert(rooms > 80, "more rooms than are kept in memory at once: " .. rooms)
    local d = aboard("space_station")
    local w = chain.state().walk
    local function ride(dir)
      for _, f in ipairs(chain.walk_layout(w).fixtures) do
        if f[1] == "lift" and f.dir == dir then w.x, w.z = f[2], f[3] end
      end
      local hint = chain.use_hint()
      sim.send("use", {})
      step()
      return hint
    end
    assert(ride(-1) == nil and (w.deck or 1) == 1, "nothing above the main deck")
    assert(ride(1):find("LIFT DOWN TO DECK 2", 1, true) and w.deck == 2, "down a deck")
    assert(interior.free(chain.walk_layout(w), w.x, w.z, function() return true end), "out beside the lift")
    local room
    for _, r in ipairs(chain.walk_layout(w).rooms) do if r.door and not room then room = r end end
    w.x, w.z = room.door.x, room.door.z + 1.2
    sim.send("use", {})
    step()
    assert(not chain.door_open("space_station", 2)(room.name) and chain.door_open("space_station")(room.name), "shut on deck 2 only")
    assert(chain.state().doors["space_station#2/" .. room.name])
    assert(ride(-1) == "LIFT UP TO THE MAIN DECK" and w.deck == nil, "back up")
    for _ = 2, interior.decks("space_station") do ride(1) end
    assert(w.deck == 11 and ride(1) == nil, "the bottom deck")
    assert(d and chain.interior_frame(d, nil, 10).y < chain.interior_frame(d).y, "lower decks are lower")
  end,
  ["rooms stream in near the Commander, a few a frame, and go when far"] = function()
    local l = interior.layout("space_station")
    local cache, made = {}, 0
    local function make(m) made = made + 1 return m end -- (counts meshes: a room with lights makes two)
    local closed = function() return false end
    local near = interior.stream(cache, l, 0, 0, closed, make)
    assert(#near == interior.PER_FRAME, "a few a frame")
    for _ = 1, 40 do near = interior.stream(cache, l, 0, 0, closed, make) end
    local loaded = 0
    for i, r in ipairs(l.rooms) do
      if cache[i] then loaded = loaded + 1 end
      assert((cache[i] ~= nil) == (interior.distance(r, 0, 0) <= interior.LOAD or r.docked ~= nil or r.name == "corridor"), r.name)
    end
    assert(loaded < #l.rooms and #near == loaded, "only what is near (and the hangars)")
    local before = made
    interior.stream(cache, l, 0, 0, closed, make)
    assert(made == before, "nothing rebuilt standing still")
    local far = l.length - 5 -- down the corridor: the front rooms go
    for _ = 1, 40 do interior.stream(cache, l, 0, far, closed, make) end
    for i, r in ipairs(l.rooms) do
      if interior.distance(r, 0, far) > interior.UNLOAD and not r.docked and r.name ~= "corridor" then assert(not cache[i], r.name) end
    end
    local door -- a door shutting rebuilds its room
    for i, r in ipairs(l.rooms) do
      if r.door and cache[i] then door = i end
    end
    if door then
      before = made
      interior.stream(cache, l, 0, far, function(name) return name == l.rooms[door].name end, make)
      assert(made > before)
    end
  end,
  ["fixtures: eat, sleep, heal, maintain, harvest; the bath and life support have none"] = function()
    local d = aboard("continental_explorer")
    local s = living.state()
    s.hunger, s.fatigue = 0.9, 0.9
    survival.state().dose, survival.state().integrity = 5, 0.5
    d.wear, d.crop = 0.8, 0.5
    assert(use_at("eat") == "EAT" and s.hunger < 0.01 and d.stores == living.STORES - 1)
    assert(use_at("sleep") == "SLEEP" and s.fatigue < 0.01)
    local l, engines, maintains = interior.layout("continental_explorer"), 0, 0
    for _, r in ipairs(l.rooms) do if r.type == "engine room" then engines = engines + 1 end end
    for _, f in ipairs(l.fixtures) do
      assert(f[1] ~= "wash", "no bath to wash in")
      if f[1] == "maintain" then maintains = maintains + 1 end
    end
    assert(maintains == engines and engines > 0, "maintained only in the engine room")
    use_at("heal")
    assert(survival.state().dose == 0 and survival.state().integrity == 1)
    local hints = {}
    for _, f in ipairs(interior.layout("continental_explorer").fixtures) do
      if f[1] == "maintain" then
        chain.state().walk.x, chain.state().walk.z = f[2], f[3]
        hints[#hints + 1] = chain.use_hint()
        sim.send("use", {})
        step()
      end
    end
    assert(#hints >= 1 and hints[1]:find("OVERHAUL 80%", 1, true) and d.wear < 0.01, "the engine room: " .. tostring(hints[1]))
    assert(use_at("harvest"):find("CROP", 1, true) and (economy.state().items.food or 0) == 0, "not ripe yet")
    d.crop = 1
    assert(use_at("harvest") == "HARVEST" and economy.state().items.food == living.HARVEST and d.crop < 0.01)
    d.stores, s.hunger = 0, 0.5
    assert(use_at("eat") == "EAT" and economy.state().items.food == living.HARVEST - 1, "a ration from the biotope")
    economy.state().items.food = 0
    assert(use_at("eat") == "THE GALLEY IS EMPTY")
    assert(use_at("workbench") == "WORKSHOP" and require("dialogue").open())
  end,
  ["needs rise; a worn-out Commander stops mending; worn engines are slower"] = function()
    local d = aboard("walker")
    local s = living.state()
    step(math.floor(60 / sim.dt))
    assert(s.hunger > 0 and s.fatigue > 0 and s.hunger > s.fatigue, "hunger first")
    assert(#living.warnings() == 0)
    s.hunger, s.fatigue = 1, 0.85
    local w = living.warnings()
    assert(#w == 2 and w[1]:find("STARVING", 1, true) and w[2] == "TIRED")
    survival.state().integrity = 0.5
    step()
    assert(survival.state().integrity == 0.5, "no mending when starving")
    assert(living.speed_factor({ wear = 0.2 }) == 1 and living.speed_factor({ wear = 1 }) == 0.5)
    d.speed = 1
    step()
    assert(d.wear > 0, "moving wears the engines")
    assert(chain.wear_screen(d)[2]:find("UPKEEP", 1, true))
  end,
  ["one upkeep meter: life support wears it too; worn out, the doll restores nothing"] = function()
    local d = aboard("continental_explorer") -- (it has life support)
    d.speed, d.wear = 0, 0
    step(60)
    local still = d.wear
    assert(still > 0, "standing still, the Commander aboard wears it")
    d.wear, d.modules = 0, { scrubbers = true }
    step(60)
    assert(math.abs(d.wear - still / 2) < 1e-9, "the scrubbers halve it")
    d.wear, d.air = 0.2, 0.9 -- a save from before: the air plant's own wear
    step()
    assert(d.air == nil and d.wear >= 0.9, "merged into the wear")
    d.wear = 1
    survival.state().oxygen = 0.5
    step(60)
    assert(survival.state().oxygen <= 0.5, "worn out: no fresh air")
    d.wear = 0
    step(60)
    assert(survival.state().oxygen > 0.5, "overhauled: the suit restored")
  end,
}

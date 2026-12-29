-- story-start spec: the title screen, a new game in the field, launching and docking the Jump Ship whole, the crews.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local title = require("title")
local story = require("story")
local crew = require("crowds")

local function new_game(o)
  game.new_game(o or { sibling = "castor" })
  sim.step(game)
end

local function sandbox() -- back to the range, for the tests after this one
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

local function fixture(kind, name)
  for _, f in ipairs(interior.layout(kind).fixtures) do
    if f[1] == name then return f end
  end
end

return {
  ["the title: continue or a new game, a sibling, a death mode; the world waits behind it"] = function()
    sandbox()
    local done = {}
    local fake = { load = function() done.load = true end, new_game = function(o) done.new = o end }
    title.open(true, 77)
    local tick = sim.tick
    assert(title.active and sim.step(game) == false and sim.tick == tick, "the simulation is held")
    assert(#title.lines() == 7 and title.lines()[6]:find("CONTINUE", 1, true), "continue is offered first")
    assert(title.choose(4, fake) == nil and title.choose(1, fake) == "continue" and done.load and not title.active)
    assert(sim.step(game) ~= false, "and let go")
    title.open(false, 77)
    assert(#title.lines() == 6 and title.choose(2, fake) == nil, "no save: only a new game")
    title.choose(1, fake)
    assert(title.step == "sibling" and title.lines()[4]:find("LOOKING FOR", 1, true))
    title.choose(2, fake)
    assert(title.step == "death" and title.choice.sibling == "castor")
    assert(title.choose(2, fake) == "start" and done.new.death == "legacy" and done.new.seed == 77 and not title.active)
    assert(title.choose(1, fake) == nil and title.draw(480, 270) == false, "closed: nothing to choose or draw")
    title.open(false, 1)
    assert(title.draw(480, 270) == true)
    title.close()
  end,
  ["a new game starts in the field: nine planets, a station at each, the chain down to a Land Explorer; the journal leads up it to Harbour"] = function()
    local universe, contracts = require("universe"), require("contracts")
    new_game({ sibling = "mira", death = "clone" })
    local s, v = chain.state(), universe.view()
    assert(game.in_story() and story.state().sibling == "mira", "the story remembers the sister")
    local worlds, by = universe.planets(v.sys), {}
    assert(#worlds == 9 and universe.landable(v.sys, v.place) and universe.tier_here() == 1, "nine planets, the home world one to walk on")
    for _, d in ipairs(s.dolls) do by[d.kind] = by[d.kind] or {} table.insert(by[d.kind], d) end
    assert(#by.space_station == 9 and by.jump_ship[1].hold.space_station == 11, "nine of the twenty stations out")
    for i, p in ipairs(worlds) do assert(by.space_station[i].world == p, "one at each planet") end
    local drop, ce, explorer = by.drop_ship[1], by.continental_explorer[1], by.land_explorer[1]
    assert(chain.find(drop.parent).world == v.place and drop.landed and chain.find(drop.parent).hold.drop_ship == 0, "its Drop Ship down")
    assert(ce.parent == drop.id and drop.hold.continental_explorer == 0 and explorer.parent == ce.id and ce.hold.land_explorer == 1)
    assert(chain.current() == explorer and not s.walk and explorer.hold.walker == 2, "at the Land Explorer's controls, its Walkers aboard")
    assert(#game.crates == 0 and not chain.suit_out() and not universe.can_jump(), "no crates, no suit out, no jump from here")
    local x, y, z = drop.x, drop.y, drop.z
    for _ = 1, 60 do sim.step(game) end
    assert(drop.x == x and drop.y == y and drop.z == z and math.abs(y - chain.ground(x, z)) < 1, "the Drop Ship stays on the ground")
    local seen = {}
    for _ = 1, 12 do -- up the chain, by the journal alone
      local line = contracts.objective()
      if line:find("MISSION BOARD", 1, true) then break end
      seen[#seen + 1] = chain.current().kind
      if line:find("O, AUTOPILOT", 1, true) then
        sim.send("autopilot", { id = chain.autopilot_target() })
        sim.step(game)
        for _ = 1, 60 * 120 do if chain.current().auto then sim.step(game) end end
      else sim.send("board", { id = chain.up() }) end
      sim.step(game)
    end
    assert(table.concat(seen, " ") == "land_explorer continental_explorer drop_ship drop_ship space_station jump_ship", table.concat(seen, " "))
    assert(chain.current().kind == "harbour" and s.walk.docked == "jump_ship" and not drop.landed, "docked at Harbour")
    new_game({ sibling = "nobody" })
    assert(story.state().sibling == "mira", "any other word is the sister")
    sandbox()
    assert(not game.in_story() and #game.crates == 3 and #chain.state().dolls == 7, "the sandbox is as it was")
  end,
  ["Harbour's main deck: a concourse instead of a bridge, a short corridor, the berth"] = function()
    local l = interior.layout("harbour")
    assert(l.concourse and not fixture("harbour", "seat"), "no seat to take")
    assert(fixture("harbour", "ramp").kind == "jump_ship" and fixture("harbour", "tram"), "a tram to the Jump Ship's boarding lift")
    local hall
    for _, r in ipairs(l.rooms) do if r.name == "concourse" then hall = r end end
    assert(hall and hall.x1 - hall.x0 == 36 and hall.height == 9 and interior.free(l, l.concourse[1], l.concourse[2], function() return true end))
    assert(#interior.plan("harbour") == 9 and interior.decks("harbour") > 20, "what a crew needs on the main deck, the rest below")
  end,
  ["the Jump Ship launches from its berth and docks again, the same ship"] = function()
    new_game()
    require("teleport").harbour()
    local s = chain.state()
    local harbour = s.dolls[1]
    local seat, deck = require("interior").find("jump_ship", "seat")
    s.walk = { doll = harbour.id, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck } -- (at the docked ship's seat)
    sim.send("use")
    sim.step(game)
    local ship = chain.current()
    assert(ship.kind == "jump_ship" and not s.walk and harbour.hold.jump_ship == 0 and ship.parent == harbour.id, "launched")
    assert(require("universe").can_jump(), "and able to jump")
    ship.modules, ship.hold.space_station = { booster = true }, 1 -- (a module fitted, a station left somewhere)
    local id = ship.id
    harbour.system = harbour.system + 1 -- (as if in another system)
    sim.send("board", { id = harbour.id })
    sim.step(game)
    assert(chain.current() == ship and chain.up() == nil, "Harbour is not here: no docking")
    harbour.system = harbour.system - 1
    sim.send("board", { id = harbour.id })
    sim.step(game)
    assert(chain.current() == harbour and s.walk.docked == "jump_ship" and harbour.hold.jump_ship == 1, "docked, on foot at its seat")
    assert(chain.find(id) == nil and harbour.kept.jump_ship == ship and not chain.here(nil), "kept whole")
    assert(s.walk.x == seat[2] and s.walk.z == seat[3] and chain.use_hint(), "and it can be launched again")
    sim.send("use")
    sim.step(game)
    local again = chain.current()
    assert(again == ship and again.id == id and again.modules.booster and again.hold.space_station == 1 and not harbour.kept.jump_ship,
      "the same ship: its ID, its module, its hold")
    local next_id = s.next
    sim.send("deploy", { kind = "space_station" })
    sim.step(game)
    assert(s.next == next_id + 1, "dolls that were never kept are made new")
    s.at = s.dolls[#s.dolls].id -- (a station cannot dock at Harbour)
    sim.send("board", { id = harbour.id })
    sim.step(game)
    assert(chain.current().kind == "space_station")
    sandbox()
  end,
  ["a player's game opens on the title; a co-op game starts without one"] = function()
    local story_flag, coop_flag = fk.story, fk.coop
    local ok, err = pcall(function()
      fk.story, fk.coop, game.titled = 5, nil, nil
      sim.reset() actions.reset() game.init()
      assert(title.active and game.in_story(), "the title, over the field")
      title.close()
      fk.story, fk.coop, game.titled, game.story_start = 5, "127.0.0.1:1", nil, nil
      sim.reset() actions.reset() game.init()
      assert(not title.active and chain.state().dolls[1].kind == "harbour", "co-op: in the field, no title")
    end)
    fk.story, fk.coop, game.titled = story_flag, coop_flag, nil
    require("net").stop()
    title.close()
    sandbox()
    assert(ok, err)
  end,
  ["crews walk their lanes, there and back, clear of the furniture"] = function()
    local l = interior.layout("harbour")
    local lanes = crew.lanes(l)
    assert(#lanes == 8 and #crew.lanes(interior.layout("walker")) == 0, "lanes only where there is a concourse")
    local open = function() return true end
    for i = 1, crew.COUNT do
      for _, t in ipairs({ 0, 13.7, 61.2, 400 }) do
        local x, z, facing = crew.at(lanes, i, t)
        assert(interior.free(l, x, z, open), "figure " .. i .. " walks where people can at " .. t)
        assert(facing == facing and math.abs(facing) <= math.pi)
      end
      local x0, z0 = crew.at(lanes, i, 5)
      local x1, z1 = crew.at(lanes, i, 5.5)
      assert(math.abs(x1 - x0) + math.abs(z1 - z0) > 0.3, "and moves")
    end
    assert(crew.draw({}, nil, interior.layout("walker"), nil, 0, 0, 0) == 0, "nothing to draw without a concourse")
  end,
}

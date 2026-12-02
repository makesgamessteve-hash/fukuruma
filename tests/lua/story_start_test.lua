-- story-start spec: the title screen, a new game at Harbour, launching and docking the Jump Ship whole, the crews.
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
  ["a new game starts at Harbour: on foot in the concourse, the Jump Ship in its berth, no test pad"] = function()
    new_game({ sibling = "mira", death = "clone" })
    local s = chain.state()
    assert(game.in_story() and story.state().sibling == "mira", "the story remembers the sister")
    assert(#s.dolls == 1 and s.dolls[1].kind == "harbour" and s.dolls[1].hold.jump_ship == 1, "Harbour alone, the ship docked")
    local hall = interior.layout("harbour").concourse
    assert(s.walk and s.walk.doll == 1 and s.walk.x == hall[1] and s.walk.z == hall[2], "on foot in the concourse")
    assert(#game.crates == 0 and not chain.suit_out() and not require("universe").can_jump(), "no crates, no suit out, no jump from here")
    new_game({ sibling = "nobody" })
    assert(story.state().sibling == "mira", "any other word is the sister")
    sandbox()
    assert(not game.in_story() and #game.crates == 3 and #chain.state().dolls == 7, "the sandbox is as it was")
  end,
  ["Harbour's main deck: a concourse instead of a bridge, a short corridor, the berth"] = function()
    local l = interior.layout("harbour")
    assert(l.concourse and not fixture("harbour", "seat"), "no seat to take")
    assert(fixture("harbour", "ramp").kind == "jump_ship" and fixture("harbour", "tram"), "a tram to the Jump Ship's ramp")
    local hall
    for _, r in ipairs(l.rooms) do if r.name == "concourse" then hall = r end end
    assert(hall and hall.x1 - hall.x0 == 36 and hall.height == 9 and interior.free(l, l.concourse[1], l.concourse[2], function() return true end))
    assert(#interior.plan("harbour") == 9 and interior.decks("harbour") > 20, "what a crew needs on the main deck, the rest below")
  end,
  ["the Jump Ship launches from its berth and docks again, the same ship"] = function()
    new_game()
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
  ["a player's game opens on the title; a co-op game starts at Harbour without one"] = function()
    local story_flag, coop_flag = fk.story, fk.coop
    local ok, err = pcall(function()
      fk.story, fk.coop, game.titled = 5, nil, nil
      sim.reset() actions.reset() game.init()
      assert(title.active and game.in_story(), "the title, over Harbour")
      title.close()
      fk.story, fk.coop, game.titled, game.story_start = 5, "127.0.0.1:1", nil, nil
      sim.reset() actions.reset() game.init()
      assert(not title.active and chain.state().dolls[1].kind == "harbour", "co-op: at Harbour, no title")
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

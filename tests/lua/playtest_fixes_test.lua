-- playtest-fixes spec: what the bot playthroughs (tools/bots) got stuck on.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local thieves = require("thieves")
local contracts = require("contracts")
local universe = require("universe")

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

local function remove(d) -- (as a recall does: out of the list, into its parent's hold)
  local list = chain.state().dolls
  for i = #list, 1, -1 do if list[i] == d then table.remove(list, i) end end
end

return {
  ["boarders aboard a doll that is recalled go with it"] = function()
    start()
    local le = find("land_explorer")
    thieves.board(le)
    remove(le)
    step()
    assert(#thieves.state().parties == 0)
    start()
  end,
  ["the Drop Ship catches its station up from the far side, keeps pace beside it, and O always has a target"] = function()
    start()
    local drop, station = find("drop_ship"), find("space_station")
    for _ = 1, 5 do
      if chain.current() == drop then break end
      sim.send("board", { id = chain.up() })
      step()
    end
    assert(chain.current() == drop)
    step()
    station.theta = (station.theta or 0) + math.pi -- round the far side of the world
    local arrived
    sim.listen("arrived", function(e) arrived = e.id end)
    sim.send("autopilot", { id = chain.autopilot_target() })
    local ticks = 0
    repeat step() ticks = ticks + 1 until arrived or ticks > 15 * 60 / sim.dt
    assert(arrived == station.id, "caught up within a quarter of an hour: " .. ticks * sim.dt .. " s")
    step(math.floor(20 / sim.dt)) -- the Commander looks away for twenty seconds
    sim.send("board", { id = station.id })
    step()
    assert(chain.current() == station, "still beside it")
    sim.send("board", { id = drop.id })
    step()
    remove(find("continental_explorer"))
    assert(chain.current() == drop and chain.autopilot_target() == station.id, "high, no explorer out: the station")
    sim.send("drive", { throttle = 1 })
    step(2)
    assert(drop.escort == nil, "the hands take over")
    start()
  end,
  ["contracts and the story send the Commander only to stars with a world to come down on"] = function()
    start()
    for _, o in ipairs(contracts.offers()) do
      assert(universe.welcoming(universe.star(o.sector, o.seed)), o.name)
    end
    local empty = { seed = 1, sector = { 0, 0, 0 } }
    local systems = require("gen.systems")
    local generate = systems.generate
    systems.generate = function() return { bodies = {} } end
    assert(not universe.welcoming(empty), "no bodies: nowhere to land")
    systems.generate = generate
  end,
  ["the journal warns of a suit running down in the heat, and of a stolen doll"] = function()
    start()
    assert(chain.on_foot())
    local environment = require("environment")
    local at = environment.at
    environment.at = function(x, z) local e = at(x, z) e.temperature = 430 return e end
    require("survival").state().power = 0.3
    assert(contracts.objective():find("430 K", 1, true), contracts.objective())
    environment.at = at
    require("survival").state().power = 1
    thieves.steal(find("land_explorer"))
    assert(contracts.objective():find("THIEVES TOOK THE", 1, true), contracts.objective())
    start()
  end,
  ["motes drift on every world, in any wind (emit takes a unit direction)"] = function()
    local archetypes = require("archetypes")
    for class in pairs(archetypes.CLASSES) do
      for _, wind in ipairs({ { 0.8, 0.35 }, { 3, -2 }, { 0, 0 } }) do
        assert(archetypes.motes(class, { 0, 2, 0 }, wind) > 0, class)
      end
    end
    assert(archetypes.motes("gas_giant", { 0, 2, 0 }) > 0, "the default")
  end,
}

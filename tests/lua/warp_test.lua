-- warp.lua (fast-forward spec): 1x/2x/4x and skip on autopilot, alone; back to 1x on what needs the Commander.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local net = require("net")
local living = require("living")
local warp = require("warp")
local feedback = require("feedback")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
  local c = chain.current()
  for _, d in ipairs(chain.state().dolls) do
    if d ~= c then return c, d end
  end
end

return {
  ["fast-forward cycles 1x, 2x, 4x only on autopilot"] = function()
    local c, other = start()
    c.auto = nil
    assert(not warp.cycle() and not warp.skip() and sim.speed == 1, "no autopilot: no fast-forward")
    c.auto = other.id
    assert(warp.cycle() and sim.speed == 2)
    assert(warp.cycle() and sim.speed == 4)
    assert(warp.cycle() and sim.speed == 1, "round again")
    assert(feedback.warp and feedback.warp.sound, "a feedback bundle")
  end,
  ["skip runs at 16x until pressed again"] = function()
    local c, other = start()
    c.auto = other.id
    warp.cycle()
    assert(warp.skip() and warp.skipping and sim.speed == warp.SKIP)
    assert(warp.skip() and not warp.skipping and sim.speed == 1)
  end,
  ["what needs the Commander drops it to 1x"] = function()
    local c, other = start()
    c.auto = other.id
    warp.skip()
    sim.emit("hazard_stop", {})
    sim.step(game)
    assert(sim.speed == 1 and not warp.skipping, "an event")
    c.auto = other.id
    warp.cycle()
    warp.update()
    assert(sim.speed == 2, "nothing new: it holds")
    living.state().hunger = 0.9
    warp.update()
    assert(sim.speed == 1, "a new need warning")
    c.auto = other.id
    warp.cycle()
    warp.update()
    assert(sim.speed == 2, "the same warning again does not stop it")
    c.auto = nil
    warp.update()
    assert(sim.speed == 1, "the autopilot ended")
    c.auto = other.id
    warp.cycle()
    net.link = {}
    assert(not warp.allowed())
    warp.update()
    net.link = nil
    assert(sim.speed == 1, "a co-op link")
  end,
  ["a new game starts at 1x"] = function()
    local c, other = start()
    c.auto = other.id
    warp.skip()
    start()
    assert(sim.speed == 1 and not warp.skipping)
  end,
}

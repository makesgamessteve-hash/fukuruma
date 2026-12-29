-- yard.lua (progression spec: credit sinks): the Harbour yard's desk; the drive's steps, licences and repairs; a damaged
-- doll slower and shorter-sighted, its damage kept through a recall; old saves' researched drive steps carried over.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local yard = require("yard")
local universe = require("universe")
local contracts = require("contracts")
local dialogue = require("dialogue")
local economy = require("economy")
local interior = require("interior")

local function step(n) for _ = 1, n or 1 do sim.step(game) end end
local function fresh()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
  step()
end
local function find(kind) for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end end

return {
  ["free play after the ending: the licences and the drive carry on, and are still for sale"] = function()
    local ok, err = pcall(function()
      game.new_game({ sibling = "mira" })
      step()
      local e, s = economy.state(), yard.state()
      e.credits = 100000
      assert(yard.buy_licence() and yard.buy_drive(), "bought before the ending")
      local reach = universe.reach()
      require("story").state().ending = "take" -- (the choice is made: the epilogue, then free play)
      step(120)
      assert(s.licence == 2 and s.drive == 1 and universe.reach() == reach, "held after the ending")
      for _, o in ipairs(contracts.offers()) do assert(o.tier <= 2, "offers up to the licence") end
      assert(yard.buy_licence() and s.licence == 3 and yard.buy_drive() and s.drive == 2, "still for sale")
    end)
    game.story_start = nil
    assert(ok, err)
  end,
  ["the yard's desk in the concourse: the drive's steps and licences, bought with credits"] = function()
    local ok, err = pcall(function()
      game.new_game({ sibling = "mira" })
      step()
      require("teleport").harbour()
      local e, s = economy.state(), yard.state()
      assert(s.drive == 0 and s.licence == 1 and universe.reach() == universe.RANGE * require("bonus").factor("jump_range"))
      for _, o in ipairs(contracts.offers()) do assert(o.tier == 1, "tier 1 only, without a licence") end
      local desk
      for _, f in ipairs(interior.layout("harbour").fixtures) do if f[1] == "yard" then desk = f end end
      local w = chain.state().walk
      w.x, w.z = desk[2], desk[3]
      assert(chain.use_hint() == "THE HARBOUR YARD", tostring(chain.use_hint()))
      sim.send("use")
      step()
      assert(dialogue.open() and dialogue.open().tree == "yard" and dialogue.text():find("TIER 1", 1, true))
      local opts = dialogue.options()
      assert(#opts == 3 and opts[1][1]:find("Drive step 1", 1, true) and opts[1][1]:find("too few", 1, true), opts[1][1])
      sim.send("choose", { option = 1 }) -- (too few credits: nothing)
      step()
      assert(s.drive == 0 and dialogue.open())
      e.credits = 10000
      local reach = universe.reach()
      sim.send("choose", { option = 1 })
      step()
      assert(s.drive == 1 and e.credits == 10000 - yard.DRIVE[1][1] and math.abs(universe.reach() - reach * 1.5) < 1e-6, "a step: half as far again")
      local before = contracts.offers()
      sim.send("choose", { option = 2 })
      step()
      assert(s.licence == 2 and e.credits == 10000 - 600 - 500 and contracts.offers() ~= before, "a licence: the board posts again")
      e.credits = 100000
      assert(yard.buy_licence() and yard.buy_licence() and yard.buy_licence() and s.licence == 5 and not yard.buy_licence(), "up to tier 5")
      assert(yard.buy_drive() and yard.buy_drive() and not yard.buy_drive() and s.drive == 3, "three steps")
      assert(#dialogue.options() == 1, "nothing left to buy: leave")
      sim.send("choose", { option = 1 })
      step()
      assert(not dialogue.open())
    end)
    fresh()
    assert(ok, err)
  end,
  ["a damaged doll is slower and sees less far, keeps its damage in a hold, and the yard repairs it"] = function()
    fresh()
    local walker = find("walker")
    assert(chain.damaged(walker) == 1)
    walker.damage = 0.6
    assert(math.abs(chain.damaged(walker) - 0.7) < 1e-9)
    local list = yard.damaged()
    assert(#list == 1 and list[1].kind == "walker" and yard.repair_price(list[1]) == 120)
    local parent = chain.find(walker.parent)
    chain.state().at = walker.id -- (the Exosuit in first: nothing may be out of a doll recalled)
    sim.send("recall", { id = find("exosuit").id })
    step()
    chain.state().at = parent.id
    sim.send("recall", { id = walker.id })
    step()
    assert(not chain.find(walker.id) and parent.damaged.walker == 0.6, "into the hold, damaged")
    list = yard.damaged()
    assert(#list == 1 and list[1].damage == 0.6)
    sim.send("deploy", { kind = "walker" })
    step()
    local again = find("walker")
    assert(again and again.damage == 0.6 and parent.damaged.walker == nil, "out again, still damaged")
    local e = economy.state()
    e.credits = 100
    assert(not yard.repair(yard.damaged()[1]) and again.damage == 0.6, "too few credits")
    e.credits = 500
    assert(yard.repair(yard.damaged()[1]) and again.damage == nil and e.credits == 380 and #yard.damaged() == 0, "repaired")
    again.kept = { drop_ship = { damage = 0.5 } } -- (a doll kept docked whole: Harbour)
    assert(#yard.damaged() == 1 and yard.repair_price(yard.damaged()[1]) == 700)
    again.kept = nil
  end,
  ["a save from before the yard: its researched drive steps become the yard's"] = function()
    fresh()
    local research = require("research")
    sim.set(economy.id, "yard", nil)
    research.state().done.drive_tuning, research.state().done.drive_harmonics = true, true
    assert(yard.state().drive == 2 and math.abs(yard.range_factor() - 1.5 * 1.4) < 1e-9)
    fresh()
  end,
}

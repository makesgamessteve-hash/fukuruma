-- story/search.lua (the main thread): from the message after the first contract, down the sibling's chain to their
-- empty Exosuit; each find opens its log; the journal's search line follows.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local story = require("story")
local search = require("story.search")
local dialogue = require("dialogue")
local universe = require("universe")

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

return {
  ["the search: six finds, six logs, the way home"] = function()
    local current, on_foot = chain.current, chain.on_foot
    local ok, err = pcall(function()
      game.new_game({ sibling = "castor" })
      sim.step(game)
      local kind = "harbour"
      chain.current = function() return { kind = kind, x = 0, y = 0, z = 0 } end
      local function check() -- a story check, now
        sim.tick = (sim.tick // story.CHECK + 1) * story.CHECK
        story.tick()
      end
      check()
      local pr = story.progress(search.id)
      assert(pr.step == 1 and search.objective() == nil, "nothing before the first contract")
      require("contracts").state().done = 1
      check()
      assert(pr.step == 2 and pr.star and search.objective():find("JUMP TO", 1, true), "the message: a star")
      local logs = {}
      sim.listen("sibling_log", function(d) logs[#logs + 1] = d.n end)
      local function arrive()
        local u = universe.state()
        u.seed, u.sector = pr.star.seed, { pr.star.sector[1], pr.star.sector[2], pr.star.sector[3] }
      end
      local function read(n)
        assert(dialogue.open() and dialogue.open().tree == "log" and dialogue.text():find("LOG " .. n, 1, true)
          and dialogue.text():find("CASTOR", 1, true), "log " .. n .. " is open, signed")
        dialogue.state().open = nil
      end
      check()
      assert(pr.step == 2, "not there yet")
      arrive() check() read(1)
      assert(pr.step == 3 and search.objective():find("SPACE STATION", 1, true))
      arrive() kind = "jump_ship" check()
      assert(pr.step == 3, "the station needs a station's controls")
      kind = "space_station" check() read(2)
      arrive() kind = "drop_ship" check() read(3)
      arrive() kind = "walker" check() read(4)
      assert(search.objective():find("THEIR WALKER", 1, true))
      arrive()
      chain.on_foot = function() return true end
      local suit = chain.suit()
      suit.x, suit.z = 0, 0
      check()
      assert(pr.walker and pr.step == 6, "their Walker on the sensors, out from the site")
      suit.x, suit.z = pr.walker[1] + 20, pr.walker[2]
      check() read(5)
      assert(search.objective():find("EXOSUIT", 1, true))
      suit.x, suit.z = pr.walker[1] + search.SUIT, pr.walker[2] + 2
      check() read(6)
      assert(pr.step == 8 and search.objective():find("HOME", 1, true), "the way home")
      assert(require("survival").state().found.threads[search.id], "the thread in the codex")
      assert(search.draw({}, { pr.walker[1], 0, pr.walker[2] }, nil) == 1 and search.draw({}, { 1e7, 0, 0 }, nil) == 0)
    end)
    chain.current, chain.on_foot = current, on_foot
    dialogue.state().open = nil
    sandbox()
    assert(ok, err)
    assert(search.objective() == nil and search.draw({}, { 0, 0, 0 }) == 0, "the sandbox: no sibling")
  end,
}

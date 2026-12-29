-- contracts spec: the mission board's offers, taking one, the journal's steps, the task done in its system, handing in.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local contracts = require("contracts")
local dialogue = require("dialogue")
local universe = require("universe")

local function step(n) for _ = 1, n or 1 do sim.step(game) end end

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

local steps = {}
steps[#steps + 1] = { "the board: three offers, the first a tutorial to the nearest star; the same until one is handed in", function()
    game.new_game({ sibling = "mira" })
    step()
    assert(contracts.objective():find("TO HARBOUR: B, UP TO THE CONTINENTAL EXPLORER", 1, true), "the journal: up the chain to Harbour")
    require("teleport").harbour()
    local offers = contracts.offers()
    assert(#offers == 3 and offers[1].tutorial and offers[1].kind == "chart")
    for _, o in ipairs(offers) do
      assert(o.tier == universe.tier(universe.star(o.sector, o.seed)) and o.tier <= 3, "a star within the first reach: tier 1 to 3")
      assert(o.pay == math.floor(contracts.PAY[o.kind] * (1 + contracts.TIER_PAY * (o.tier - 1)) * require("bonus").factor("pay")), "paid by its tier")
    end
    assert(contracts.offers() == offers, "the same offers until something changes")
    local home = universe.state().seed
    for _, o in ipairs(offers) do assert(o.seed ~= home and o.name, "another star, with a name") end
    assert(contracts.objective():find("MISSION BOARD", 1, true), "the journal: take a contract")
  end }
steps[#steps + 1] = { "tiers: Harbour's star is the first; the bands; the board shows each offer's tier and risk", function()
    local home = universe.star(universe.state().home_sector, universe.state().home)
    assert(universe.tier(home) == 1 and universe.tier_here() == 1)
    local function at(ly) return universe.tier({ position = { home.position[1] + ly, home.position[2], home.position[3] } }) end
    assert(at(7.9) == 1 and at(8) == 2 and at(16) == 3 and at(28) == 4 and at(42) == 5 and at(500) == 5)
    dialogue.menu("board", "board")
    local o = contracts.offers()[2]
    assert(dialogue.options()[2][1]:find("(tier " .. o.tier, 1, true), dialogue.options()[2][1])
    sim.send("choose", { option = #dialogue.options() }) -- (leave)
    step()
    assert(not dialogue.open())
  end }
steps[#steps + 1] = { "F at the board opens it; taking a contract; the journal leads to the ship, the seat, the jump", function()
    local l = interior.layout("harbour")
    local board
    for _, f in ipairs(l.fixtures) do if f[1] == "board" then board = f end end
    assert(board and interior.free(l, board[2], board[3], function() return true end), "the board's place is free")
    local s = chain.state()
    s.walk.x, s.walk.z = board[2], board[3]
    assert(chain.use_hint():find("MISSION BOARD", 1, true), tostring(chain.use_hint()))
    sim.send("use")
    step()
    assert(dialogue.open() and dialogue.open().tree == "board" and #dialogue.options() == 4, "three offers and leave")
    local first = contracts.offers()[1]
    sim.send("choose", { option = 1 })
    step()
    assert(contracts.active() == first and not dialogue.open(), "taken")
    assert(not contracts.take(2), "one at a time")
    assert(contracts.objective():find("TRAM", 1, true), "the journal: to the ship")
    local seat, deck = interior.find("jump_ship", "seat")
    s.walk = { doll = 1, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck }
    assert(contracts.objective():find("CROWN", 1, true), "aboard at its berth: up to the Crown's seat")
    sim.send("use")
    step()
    assert(chain.current().kind == "jump_ship" and contracts.objective():find("GALAXY MAP", 1, true), "at the controls: jump")
    sim.send("use") -- (up from the seat: back to it)
    step()
    assert(contracts.objective():find("SEAT", 1, true))
    sim.send("use")
    step()
    sim.send("jump", { sector = first.sector, seed = first.seed })
    step(2)
    assert(universe.state().seed == first.seed and contracts.active().arrived, "arrived in the contract's system")
    assert(contracts.objective():find("DEPLOY", 1, true) or contracts.objective():find("DOWN TO", 1, true), "the journal: the next doll down: " .. contracts.objective())
    assert(not contracts.active().complete)
  end }
steps[#steps + 1] = { "the task done there, handed in at the board, paid, new contracts posted", function()
    local on_foot, current = chain.on_foot, chain.current
    chain.on_foot, chain.current = function() return true end, function() return { kind = "exosuit" } end
    contracts.tick() -- (as if the Exosuit stood on the ground here)
    chain.on_foot, chain.current = on_foot, current
    local a = contracts.active()
    local line = contracts.objective()
    assert(a.complete and (line:find("DONE", 1, true) or line:find("DOCK", 1, true) or line:find("HAND IT IN", 1, true)), "charted: " .. line)
    step(3)
    assert(a.complete, "and stays done")
    local credits = require("economy").state().credits
    local before = contracts.offers
    assert(contracts.hand_in() and require("economy").state().credits == credits + a.pay, "paid")
    assert(not contracts.active() and contracts.state().done == 1 and not contracts.hand_in(), "handed in once")
    local offers = contracts.offers()
    assert(#offers == 3 and not offers[1].tutorial, "new offers, no tutorial now")
    assert(before)
  end }
steps[#steps + 1] = { "a sample contract: done when a sample is taken in its system", function()
    contracts.take(1)
    local a = contracts.active()
    a.kind = "sample"
    local e = require("economy").state()
    step()
    assert(a.complete == nil or a.kind == "sample")
    if universe.state().seed == a.seed then
      e.samples.grazer = (e.samples.grazer or 0) + 1
      step()
      assert(a.complete, "sampled")
    else
      a.seed = universe.state().seed
      step()
      e.samples.grazer = (e.samples.grazer or 0) + 1
      step()
      assert(a.complete, "sampled")
    end
    assert(contracts.objective():find("DONE", 1, true) or contracts.objective():find("DOCK", 1, true) or contracts.objective():find("HAND IT IN", 1, true))
    a.complete = false
    local on_foot = chain.on_foot
    chain.on_foot = function() return true end
    assert(contracts.objective():find("SAMPLE", 1, true), "on foot: take a sample")
    chain.on_foot = on_foot
    assert(contracts.descent(), "otherwise: the next step down")
    a.arrived = false
    local current = chain.current
    chain.current = function() return { kind = "walker" } end
    assert(contracts.objective():find("BACK TO THE JUMP SHIP", 1, true))
    chain.current = current
    dialogue.menu("board", "board")
    assert(#dialogue.options() == 1 and dialogue.trees.board.nodes.board.text():find("YOUR CONTRACT", 1, true))
    a.complete = true
    assert(#dialogue.options() == 2 and dialogue.trees.board.nodes.board.text():find("DONE", 1, true))
  end }

return {
  ["a contract from the board to the hand-in: offers, the journal's steps, the task, the pay"] = function()
    local on_foot, current = chain.on_foot, chain.current
    local ok, err = pcall(function()
      for _, st in ipairs(steps) do
        local fine, e = pcall(st[2])
        if not fine then error(st[1] .. ": " .. tostring(e), 0) end
      end
    end)
    chain.on_foot, chain.current = on_foot, current
    dialogue.state().open = nil
    sandbox()
    assert(ok, err)
  end,
  ["the journal's way down names the next key and doll"] = function()
    local saved = { walking = chain.walking, on_foot = chain.on_foot, current = chain.current, down = chain.down, next_kind = chain.next_kind, find = chain.find }
    local ok, err = pcall(function()
      chain.walking = function() return { doll = 1 } end
      assert(contracts.descent():find("SEAT", 1, true))
      chain.walking = function() return nil end
      chain.on_foot = function() return true end
      assert(contracts.descent():find("EXOSUIT", 1, true))
      chain.on_foot = function() return false end
      chain.current = function() return { kind = "jump_ship", x = 0, y = 3e7, z = 0, hold = {} } end
      chain.next_kind = function() return nil end
      chain.down = function() return 9 end
      chain.find = function() return { kind = "space_station" } end
      assert(contracts.descent():find("N: DOWN TO THE SPACE STATION", 1, true))
      chain.down = function() return nil end
      chain.next_kind = function() return "space_station" end
      assert(contracts.descent():find("T: DEPLOY THE SPACE STATION", 1, true))
      chain.next_kind = function() return nil end
      assert(contracts.descent():find("CHOOSE A WORLD", 1, true), "in orbit with nothing to deploy: survey")
      chain.current = function() return { kind = "drop_ship", x = 0, y = 4e5, z = 0, hold = {} } end
      chain.next_kind = function() return "continental_explorer" end
      assert(contracts.descent():find("DESCEND", 1, true), "high up with a doll for the ground: descend first")
      chain.current = function() return { kind = "walker", x = 0, y = 0, z = 0, hold = {} } end
      chain.next_kind = function() return nil end
      assert(contracts.descent():find("EXOSUIT", 1, true))
    end)
    for k, v in pairs(saved) do chain[k] = v end
    assert(ok, err)
  end,
  ["a marvel contract: its world first, then walking into the marvel"] = function()
    local ok, err = pcall(function()
      game.new_game({ sibling = "mira" })
      step()
      local u = universe.state()
      local c = contracts.state()
      c.done = 1
      c.active = { kind = "marvel", seed = u.seed, sector = u.sector, name = "HERE", pay = 320,
        marvel = { id = "crystal_forest", body = u.place + 1, world = "ANOTHER" } }
      local can = universe.can_survey
      universe.can_survey = function() return true end
      contracts.tick()
      assert(contracts.objective():find("CHOOSE ANOTHER", 1, true), "its world first: " .. contracts.objective())
      universe.can_survey = function() return false end
      assert(contracts.objective():find("ANOTHER", 1, true) or contracts.objective():find("WRONG WORLD", 1, true))
      universe.can_survey = can
      c.active.marvel.body = u.place
      local on_foot = chain.on_foot
      chain.on_foot = function() return true end
      assert(contracts.objective():find("CRYSTAL FOREST", 1, true), "on foot: find it")
      chain.on_foot = on_foot
      require("sensors").state().marvels = { [u.seed .. "/" .. u.place .. "#crystal_forest"] = true }
      contracts.tick()
      assert(c.active.complete, "walked in: done")
      local offers
      c.offers, c.active = nil, nil
      offers = contracts.offers()
      assert(#offers == 3 and (offers[3].kind ~= "marvel" or offers[3].marvel.id), "a marvel offer names its marvel")
    end)
    sandbox()
    assert(ok, err)
  end,
}

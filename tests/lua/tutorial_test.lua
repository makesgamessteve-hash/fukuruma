-- The first contract played through, following only what the journal says: from Harbour's board to the ground of the
-- contract's star and back to hand it in. No shortcuts beyond pressing what the journal names.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local contracts = require("contracts")
local universe = require("universe")
local dialogue = require("dialogue")

local function step(n) for _ = 1, n or 1 do sim.step(game) end end

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

local function fixture(kind, name)
  for _, f in ipairs(interior.layout(kind).fixtures) do if f[1] == name then return f end end
end

return {
  ["the first contract, following the journal from the board to the ground and home"] = function()
    local ok, err = pcall(function()
      game.new_game({ sibling = "mira" })
      step()
      require("teleport").harbour()
      local s = chain.state()
      local board = fixture("harbour", "board")
      s.walk.x, s.walk.z = board[2], board[3]
      sim.send("use") step()
      sim.send("choose", { option = 1 }) step()
      local c = contracts.active()
      assert(c and c.tutorial)
      local seat, deck = require("interior").find("jump_ship", "seat") -- (the tram and the ramp: walked in the story-start scenario)
      s.walk = { doll = 1, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck }
      sim.send("use") step()
      assert(contracts.objective():find("GALAXY MAP", 1, true))
      local home = universe.state()
      home = { seed = home.seed, sector = { home.sector[1], home.sector[2], home.sector[3] } }
      sim.send("jump", { sector = c.sector, seed = c.seed }) step(2)
      assert(universe.state().seed == c.seed, "jumped")
      local trail = {}
      for _ = 1, 400 do -- follow the journal
        local line = contracts.objective()
        if trail[#trail] ~= chain.current().kind .. ": " .. line then trail[#trail + 1] = chain.current().kind .. ": " .. line end
        if c.complete then break end
        if line:find("^HOLD C: DESCEND") then sim.send("drive", { throttle = 0, turn = 0, lift = -1 }) step(30)
        elseif line:find("^T: DEPLOY") then sim.send("deploy", { kind = chain.next_kind() }) step(2)
        elseif line:find("^N: DOWN") then sim.send("board", { id = chain.down() }) step(2)
        elseif line:find("CHOOSE A WORLD") then
          local sys = universe.view().sys
          local target
          for i in ipairs(sys.bodies) do if universe.landable(sys, i) and not target then target = i end end
          sim.send("survey", { place = target }) step(2)
          dialogue.state().open = nil
        elseif line:find("SEAT", 1, true) then
          local f = fixture(chain.walk_kind(), "suit")
          local w = chain.walking()
          if f then w.x, w.z = f[2] - (f[2] > 0 and 1.2 or -1.2), f[3] end
          sim.send("use") step(2)
        elseif line:find("EXOSUIT", 1, true) then
          if chain.current().kind ~= "exosuit" then sim.send("deploy", { kind = "exosuit" }) end
          step(40)
        else error("the journal says something the test cannot follow: " .. line) end
      end
      assert(c.complete, "charted, following the journal: " .. table.concat(trail, " | "))
      local credits = require("economy").state().credits
      for _ = 1, 400 do -- and home, following the journal again
        local line = contracts.objective()
        local entry = chain.current().kind .. ": " .. line:gsub("%d+", "#")
        if trail[#trail] ~= entry then trail[#trail + 1] = entry end
        if not contracts.active() then break end
        if line:find("^DONE: B, UP") then sim.send("board", { id = chain.up() }) step(2)
        elseif line:find("JUMP HOME", 1, true) then sim.send("jump", home) step(2)
        elseif line:find("^B: DOCK") then sim.send("board", { id = chain.up() }) step(2)
        elseif line:find("^DONE: P,") then sim.send("teleport", { id = chain.teleport_target() }) step(2)
        elseif line:find("^DONE: O,") then sim.send("autopilot", { id = chain.autopilot_target() }) step(60)
        elseif line:find("SEAT", 1, true) then
          local f = fixture(chain.walk_kind(), "seat")
          chain.walking().x, chain.walking().z = f[2], f[3]
          sim.send("use") step(2)
        elseif line:find("HAND IT IN", 1, true) then
          local b = fixture("harbour", "board")
          s.walk = { doll = s.at, x = b[2], z = b[3] }
          sim.send("use") step()
          sim.send("choose", { option = 1 }) step()
        else error("the journal says something the test cannot follow: " .. line) end
      end
      assert(not contracts.active() and require("economy").state().credits == credits + c.pay,
        "handed in and paid, following the journal: ..." .. table.concat(trail, " | "):sub(-900))
    end)
    dialogue.state().open = nil
    sandbox()
    assert(ok, err)
  end,
}

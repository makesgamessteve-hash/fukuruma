-- landing-sites spec: surveying another world of the system from a bridge in orbit, choosing a site on it, and what
-- may not be done (with the chain down on the ground, or from anywhere but a bridge in orbit).
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local universe = require("universe")
local dialogue = require("dialogue")

local function step(n) for _ = 1, n or 1 do sim.step(game) end end

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

return {
  ["a world and a site, chosen from a bridge in orbit with the chain up"] = function()
    local ok, err = pcall(function()
      sandbox()
      step()
      assert(not universe.can_survey(), "the sandbox: dolls on the ground")
      local refused = false
      sim.listen("survey_refused", function() refused = true end)
      sim.send("survey", { place = 1 })
      step()
      assert(refused, "refused, and the game says so")
      game.new_game({ sibling = "mira" })
      step()
      local down, explorer = {}, chain.current() -- (what stands on the ground and in the sky of the home world)
      for _, d in ipairs(chain.state().dolls) do if d.world and d.kind ~= "space_station" and d.kind ~= "harbour" then down[#down + 1] = d end end
      local x, y, z = explorer.x, explorer.y, explorer.z
      require("teleport").harbour()
      assert(not universe.can_survey(), "on foot at Harbour: not from here")
      local seat, deck = interior.find("jump_ship", "seat")
      chain.state().walk = { doll = 1, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck }
      sim.send("use")
      step()
      assert(chain.current().kind == "jump_ship" and universe.can_survey() and not universe.can_survey(universe.state().place),
        "at the Jump Ship's controls: to another world, not to another site here, with the chain down")
      local u = universe.state()
      local home, key = u.place, universe.key()
      local sites = universe.sites()
      assert(#sites >= 1 and #sites <= universe.SITES and sites[1].label, "the home world's sites")
      local sys = universe.view().sys
      local other
      for i in ipairs(sys.bodies) do if i ~= home and sys.bodies[i].kind == "planet" and universe.landable(sys, i) then other = i end end
      assert(other, "another world with ground in the home system")
      for i, body in ipairs(sys.bodies) do
        if body.kind == "belt" then assert(not universe.survey(i, 1), "no planet and no ground: refused") break end
      end
      sim.send("survey", { place = other })
      step()
      assert(u.place == other and u.site == nil and universe.key() ~= key, "on the other world")
      assert(not chain.here(chain.state().dolls[1]) and chain.up() == nil, "Harbour stays at its own world")
      for _, d in ipairs(down) do assert(not chain.here(d), "and so do the dolls down there: " .. d.kind) end
      assert(chain.find(chain.down()).kind == "space_station" and chain.find(chain.down()).world == other, "that world's station")
      assert(dialogue.open() and dialogue.open().tree == "sites", "its sites are offered")
      local options = dialogue.options()
      assert(#options == #universe.sites() + 1 and options[#options][1]:find("Stay", 1, true))
      if #universe.sites() >= 2 then
        sim.send("choose", { option = 2 })
        step(2)
        assert(u.site == 2 and universe.key():sub(-2) == "/2" and universe.view().site == 2, "site 2: its own key")
      else
        dialogue.state().open = nil
      end
      dialogue.state().open = nil
      sim.send("survey", { place = home })
      step()
      assert(u.place == home and u.site == nil and universe.key() == key, "and home again")
      assert(not dialogue.open() and chain.here(explorer) and explorer.x == x and explorer.y == y and explorer.z == z,
        "the dolls stand where they stood, and no other site is offered")
      assert(not universe.survey(home, 9) and not universe.survey(999, 1), "no such site or world")
      for i, body in ipairs(sys.bodies) do -- a planet without ground: the globe below, nobody to set down
        if body.kind == "planet" and not universe.landable(sys, i) then
          assert(universe.survey(i, 1) and not universe.ground() and universe.globe().radius == body.radius)
          step(3)
          assert(chain.down(), "its station")
        end
      end
    end)
    dialogue.state().open = nil
    sandbox()
    assert(ok, err)
  end,
}

-- secrets.lua and the deeper progression (M21): hidden caches, Maker shards and field notes; the research tree's tiers,
-- the suit's cells and tanks; the paged crafting.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local sensors = require("sensors")
local secrets = require("secrets")
local dialogue = require("dialogue")
local research = require("research")
local survival = require("survival")

local function fresh(story)
  game.story_start = story
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

return {
  ["each world hides two caches and a shard; a story's worlds a field note too; taking them"] = function()
    local ok, err = pcall(function()
      fresh({ sibling = "castor" })
      local list = {}
      secrets.populate("5/1", list, function() return 1 end)
      local kinds = {}
      for _, h in ipairs(list) do kinds[h.kind] = (kinds[h.kind] or 0) + 1 end
      assert(kinds.cache == 2 and kinds.shard == 1 and kinds.note == 1, "in a story game: a note as well")
      assert(sensors.HAZARDS.cache.size[1] < 0.5, "too small for any sensors but the suit's")
      local hz = sensors.hazards()
      local e = require("economy").state()
      local function take(kind)
        for i, h in ipairs(hz) do
          if h.kind == kind then
            local p = chain.suit()
            p.x, p.z = h.x, h.z
            local on_foot = chain.on_foot
            chain.on_foot = function() return true end
            local found, at = secrets.near()
            chain.on_foot = on_foot
            assert(found == h and at == i)
            secrets.take(h, i)
            return
          end
        end
        error("no " .. kind)
      end
      local credits = e.credits
      take("cache")
      assert(e.credits > credits and dialogue.open().tree == "lore" and dialogue.text():find("CREDITS", 1, true))
      dialogue.state().open = nil
      local exotic = e.samples.exotic or 0
      take("shard")
      assert(e.samples.exotic == exotic + 1 and dialogue.text():find("EIGHT", 1, true), "the Makers' first line")
      dialogue.state().open = nil
      take("note")
      assert(dialogue.text():find("CASTOR'S NOTE", 1, true), "the sibling's first note")
      dialogue.state().open = nil
      local m, n = secrets.read()
      assert(m == 1 and n == 1 and survival.codex_size(survival.state().found) >= 2, "the lore in the codex")
      assert(secrets.draw({}, { 0, 0, 0 }, 1) >= 0)
      fresh(nil)
      local plain = {}
      secrets.populate("5/1", plain, function() return 1 end)
      assert(#plain == 3, "no notes outside the story")
    end)
    dialogue.state().open = nil
    fresh(nil)
    assert(ok, err)
  end,
  ["the research tree: eighteen projects and more, tiers after tiers; cells and tanks last longer"] = function()
    fresh(nil)
    assert(#research.tree >= 18) -- (the drive's three went to the Harbour yard: yard.lua)
    local ids = {}
    for _, n in ipairs(research.tree) do ids[n[1]] = true end
    for _, n in ipairs(research.tree) do
      for _, a in ipairs(n.after or {}) do assert(ids[a], n[1] .. " follows " .. a .. ", which exists") end
    end
    research.state().done.cell_chemistry, research.state().done.rebreather = true, true
    assert(survival.power_factor() == 1.5 and survival.oxygen_factor() == 1.5)
    local items = require("economy").state().items
    items.cell, items.air = 1, 1
    local s = survival.state()
    s.power, s.oxygen = 0, 0
    survival.tick()
    assert(s.power > 0.9 and items.cell == 0, "a power cell when the power runs out")
  end,
}

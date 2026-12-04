-- dangers.lua (M20): each world's swarms, snappers and behemoth; the weather's bite; what each does.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local sensors = require("sensors")
local survival = require("survival")
local dangers = require("dangers")

local function fresh()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

return {
  ["every world has swarms and snapper beds, beyond the landing site, more the higher its tier"] = function()
    local list, n = {}, 0
    dangers.populate("7/2", list, function() n = n + 1 return n end, 3)
    local count = {}
    for _, h in ipairs(list) do
      count[h.kind] = (count[h.kind] or 0) + 1
      assert(h.x * h.x + h.z * h.z > 250 * 250, "out beyond the site")
    end
    assert(count.swarm == 3 and count.snapper == 12 and count.behemoth == 1, "tier 3: a behemoth")
    local again = {}
    dangers.populate("7/2", again, function() return 0 end, 3)
    assert(again[1].x == list[1].x, "the same every time")
    local last = 0
    for tier = 1, 5 do
      local l = {}
      dangers.populate("7/2", l, function() return 0 end, tier)
      assert(#l > last, "tier " .. tier .. " has more than the one before")
      last = #l
    end
    local calm = {}
    dangers.populate("7/2", calm, function() return 0 end, 1)
    for _, h in ipairs(calm) do assert(h.kind ~= "behemoth", "no behemoth near Harbour") end
  end,
  ["swarms, snappers, behemoths and the weather each bite"] = function()
    local weather = dangers.weather
    local ok, err = pcall(function()
      fresh()
      local hazards = sensors.hazards()
      local s, p = survival.state(), chain.suit()
      local every = math.floor(1 / sim.dt)
      local hurt = 0
      local function bite(h, x, z, second)
        p.x, p.z = x, z
        sim.tick = every * (second or 2)
        dangers.tick(function(a) hurt = hurt + a end)
      end
      local function of(kind) for _, h in ipairs(hazards) do if h.kind == kind then return h end end end
      local swarm, snapper = of("swarm"), of("snapper")
      assert(swarm and snapper and not of("behemoth"), "the home world (tier 1) has swarms and snappers, no behemoth")
      local behemoth = sensors.place("behemoth", p.x + 3000, p.z, 40) -- (as on a world farther out)
      dangers.weather = function() return "clear", 0 end
      local f = s.filter
      bite(swarm, swarm.x, swarm.z)
      assert(hurt > 0 and s.filter < f, "a swarm eats at the suit")
      hurt = 0
      bite(snapper, snapper.x, snapper.z, 4)
      assert(hurt > 0, "a snapper bites")
      hurt = 0
      bite(behemoth, behemoth.x, behemoth.z, 10)
      assert(hurt >= dangers.BEHEMOTH.harm, "a behemoth tramples whoever is on foot in its way")
      local walker
      for _, d in ipairs(chain.state().dolls) do if d.kind == "walker" then walker = d end end
      walker.x, walker.z = behemoth.x, behemoth.z
      p.x, p.z = 0, 0
      bite(behemoth, 0, 0, 20)
      assert((walker.damage or 0) > 0, "and the Walker standing in it")
      hurt = 0
      dangers.weather = function() return "sandstorm", 1 end
      f = s.filter
      bite(nil, 0, 0, 30)
      assert(s.filter < f, "a sandstorm loads the filter")
      dangers.weather = function() return "snow", 1 end
      local pw = s.power
      bite(nil, 0, 0, 31)
      assert(s.power < pw, "snow drains the power")
      dangers.weather = function() return "storm", 1 end
      local struck = 0
      for second = 100, 1100 do
        local before = hurt
        bite(nil, 0, 0, second)
        if hurt > before then struck = struck + 1 end
      end
      assert(struck > 0 and struck < 200, "lightning strikes near, now and then: " .. struck)
      dangers.weather = weather
      local kind = dangers.weather()
      assert(type(kind) == "string")
      assert(dangers.draw({}, { snapper.x, 0, snapper.z }, 1) >= 1 and dangers.draw({}, { swarm.x, 0, swarm.z }, 1) >= 1)
    end)
    dangers.weather = weather
    fresh()
    assert(ok, err)
  end,
  ["ruins show their order by marks or by heights; the natives say which"] = function()
    local artifacts = require("artifacts")
    local kinds = {}
    for i = 1, 40 do kinds[artifacts.of("9/" .. i).kind] = true end
    assert(kinds.marks and kinds.heights, "both kinds of ruin among forty worlds")
    local tree = require("dialogue").trees.natives.nodes.ruins
    fresh()
    assert(type(tree.text) == "function" and tree.text():find("pillars", 1, true))
    local of = artifacts.of
    artifacts.of = function(key) local s = of(key) s.kind = "heights" return s end
    local text = tree.text()
    artifacts.of = of
    assert(text:find("smallest first", 1, true), "the natives' hint follows the ruin")
  end,
}

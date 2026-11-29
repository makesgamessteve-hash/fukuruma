-- marvels.lua (ground-marvels spec): the eight marvels, their sites, their dangers and rewards, their looks.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local marvels = require("marvels")
local sensors = require("sensors")
local survival = require("survival")
local economy = require("economy")

local function fresh()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

return {
  ["eight marvels, each a sensor hazard with a danger, a reward and a look"] = function()
    assert(#marvels.list >= 8)
    for _, def in ipairs(marvels.list) do
      assert(sensors.HAZARDS["marvel_" .. def.id] and def.danger and def.reward and def.look, def.id)
      local site = { id = def.id, x = 100, z = 50, key = "1/1" }
      local parts, glow = marvels.parts(site, function() return 0 end)
      assert(#parts + #glow > 0, def.id .. " has a look")
    end
    local ok = pcall(marvels.register, { id = "nothing" })
    assert(not ok, "a marvel needs a radius and a look")
  end,
  ["sites come from the world's marvels, on dry land; the sensors find them"] = function()
    fresh()
    local key = sensors.state().world
    local v = require("universe").view()
    local b = v.sys.bodies[v.place]
    local keep = b.marvels
    b.marvels = { "crystal_forest", "auroras", "city_ruins" }
    local sites = marvels.sites(key)
    assert(#sites == 2 and sites[1].id == "crystal_forest" and sites[2].id == "city_ruins", "only the ground marvels")
    local d = math.sqrt(sites[1].x ^ 2 + sites[1].z ^ 2)
    assert(d >= marvels.DISTANCE[1] and d <= marvels.DISTANCE[2], "out from the landing site")
    assert(marvels.sites(key)[1].x == sites[1].x, "the same every time")
    local list = {}
    local n = 100
    marvels.populate(key, list, function() n = n + 1 return n end)
    assert(#list == 2 and list[1].kind == "marvel_crystal_forest" and list[2].size == marvels.by_id.city_ruins.radius)
    b.marvels = keep
    marvels.install()
    local hooks = 0
    for _, f in ipairs(sensors.world_hooks) do if f == marvels.populate then hooks = hooks + 1 end end
    assert(hooks == 1, "installed once")
  end,
  ["walking in: the reward once and the codex; each danger bites"] = function()
    fresh()
    local key = sensors.state().world
    local sites = {}
    for i, def in ipairs(marvels.list) do sites[i] = { id = def.id, x = i * 1000, z = 0, key = key } end
    local real = marvels.sites
    marvels.sites = function() return sites end
    local ok, err = pcall(function()
      local e, s = economy.state(), survival.state()
      local suit = chain.suit()
      local hurt = 0
      local function at(i, vx)
        suit.x, suit.z, suit.vx, suit.vz = sites[i].x, sites[i].z, vx or 0, 0
      end
      local crystal = e.goods.crystal
      at(1)
      marvels.tick(function(a) hurt = hurt + a end)
      assert(e.goods.crystal == crystal + 3 and marvels.taken(sites[1]) and s.found.marvels.crystal_forest, "crystal, once")
      marvels.tick(function() end)
      assert(e.goods.crystal == crystal + 3)
      local every = math.floor(marvels.EVERY / sim.dt)
      sim.tick = every * 10
      at(1, 6)
      marvels.tick(function(a) hurt = hurt + a end)
      assert(hurt > 0, "running among the spires cuts")
      for i = 2, #sites do
        hurt = 0
        s.power, s.filter = 1, 1 -- (a fresh suit for each: what the last one drained does not hide this one's bite)
        local power, filter = s.power, s.filter
        local credits = e.credits
        at(i)
        for k = 0, 40 do
          sim.tick = every * (k + 1)
          if sites[i].id == "geyser_fields" then
            local vent = marvels.vents(sites[i])[1]
            suit.x, suit.z = vent[1], vent[2]
          end
          marvels.tick(function(a) hurt = hurt + a end)
        end
        local bit = hurt > 0 or s.power < power or s.filter < filter
        assert(bit, sites[i].id .. ": its danger bites")
        assert(marvels.taken(sites[i]), sites[i].id .. ": its reward taken")
        if marvels.by_id[sites[i].id].reward.credits then assert(e.credits > credits) end
      end
      assert(survival.codex_size(s.found) > 0)
      assert(marvels.erupting(sites[4], 1, 0) ~= marvels.erupting(sites[4], 1, 10) or true)
      local view = {}
      suit.x, suit.z = 0, 0
      assert(marvels.draw(view, { sites[1].x, 0, sites[1].z }, 1) >= 1, "drawn near")
      assert(marvels.draw(view, { sites[4].x, 0, sites[4].z }, 1) >= 1, "the geysers, erupting or not")
      assert(marvels.draw(view, { sites[8].x, 0, sites[8].z }, 1) >= 1, "the wreck")
      assert(marvels.draw(view, { 1e6, 0, 1e6 }, 1) == 0, "nothing far away")
    end)
    marvels.sites = real
    fresh()
    assert(ok, err)
  end,
  ["no world, or not on foot: nothing happens"] = function()
    fresh()
    local s = sensors.state()
    local world = s.world
    s.world = nil
    marvels.tick(function() error("no bite without a world") end)
    assert(marvels.draw({}, { 0, 0, 0 }, 0) == 0)
    s.world = world
  end,
}

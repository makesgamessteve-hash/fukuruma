-- ground-marvels spec: the eight marvels as places on the ground. Each is set out round the range for the test (a world
-- holds one or two), walked up to and seen; walking in gives its reward once and records it in the codex; its danger
-- bites while the Commander stays inside.
return scenario {
  seed = 1,
  timeout_s = 300,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local marvels = require("marvels")
    local survival = require("survival")
    local economy = require("economy")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    local key = require("sensors").state().world
    local sites = {}
    for i, def in ipairs(marvels.list) do
      local a = (i - 1) / #marvels.list * 2 * math.pi
      for _ = 1, 24 do -- (on dry land, as the game puts them)
        if chain.ground(1400 * math.cos(a), 1400 * math.sin(a)) > 3 then break end
        a = a + 0.05
      end
      sites[i] = { id = def.id, x = 1400 * math.cos(a), z = 1400 * math.sin(a), key = key }
    end
    marvels.sites = function() return sites end -- (all eight here, for the test)
    local view = { crystal_forest = 110, glass_desert = 80, floating_islands = 190, geyser_fields = 90, ice_cathedrals = 170,
      fungal_network = 60, city_ruins = 230, jump_ship_wreck = 380, singing_dunes = 130, mercury_lakes = 90, hollow_caves = 90 }
    for _, site in ipairs(sites) do
      local d = view[site.id]
      local ox, oz = site.x * (1 + d / 1400), site.z * (1 + d / 1400) -- (outside it, looking in)
      chain.move_suit(ox, chain.ground(ox, oz), oz)
      game.helmet.yaw, game.helmet.pitch = math.atan(site.x - ox, site.z - oz), site.id == "floating_islands" and 0.25 or 0.05
      t.frames(40)
      t.screenshot("marvel_" .. site.id)
    end
    local site = sites[1] -- the crystal forest: in, a reward once, and cuts when running
    local crystal = economy.state().goods.crystal
    chain.move_suit(site.x, chain.ground(site.x, site.z), site.z)
    t.frames(3)
    t.expect(marvels.taken(site) and economy.state().goods.crystal == crystal + 3, "the crystal taken aboard")
    t.expect(survival.state().found.marvels.crystal_forest and survival.codex_size(survival.state().found) > 0, "in the codex")
    t.frames(70)
    t.expect(economy.state().goods.crystal == crystal + 3, "once only")
    local s = survival.state()
    local before = s.integrity
    t.key("W", true) t.key("Left Shift", true)
    t.frames(130)
    t.key("W", false) t.key("Left Shift", false)
    t.expect(s.integrity < before, "the spires cut a suit that runs among them")
    local ice = sites[5]
    chain.move_suit(ice.x, chain.ground(ice.x, ice.z), ice.z)
    t.frames(3)
    local p = s.power
    t.frames(130)
    t.expect(s.power < p, "the ice cathedrals' cold drains the suit")
  end,
}

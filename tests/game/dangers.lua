-- danger-and-variety spec: a world's new dangers seen and felt: a bed of snappers (one bites), a micro-swarm drifting,
-- and a behemoth as big as a Walker (placed: Harbour's own world is tier 1, too calm for one); and a ruin whose pillars show their order by height.
return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local sensors = require("sensors")
    local survival = require("survival")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    local function of(kind) for _, h in ipairs(sensors.hazards()) do if h.kind == kind then return h end end end
    local function look(h, d, pitch, shot)
      local x, z = h.x - d, h.z - d * 0.3
      chain.move_suit(x, chain.ground(x, z), z)
      game.helmet.yaw, game.helmet.pitch = math.atan(h.x - x, h.z - z), pitch
      t.frames(40)
      t.screenshot(shot)
    end
    look(of("snapper"), 8, -0.25, "danger_snappers")
    local snapper = of("snapper")
    local s = survival.state()
    local before = s.integrity
    chain.move_suit(snapper.x + 1, chain.ground(snapper.x + 1, snapper.z), snapper.z)
    t.frames(130)
    t.expect(s.integrity < before, "the snapper bites")
    look(of("swarm"), 14, -0.1, "danger_swarm")
    t.expect(of("behemoth") == nil, "Harbour's own world (tier 1): no behemoth")
    local p = chain.suit()
    local behemoth = sensors.place("behemoth", p.x + 3000, p.z, 45) -- (as on a world farther out)
    t.frames(1) -- (it takes up its roaming place)
    look(behemoth, 160, 0.15, "danger_behemoth")
    local artifacts = require("artifacts")
    local of_site = artifacts.of
    artifacts.of = function(key) local site = of_site(key) site.kind = "heights" return site end
    local site = artifacts.of(sensors.state().world)
    chain.move_suit(site.x - 30, chain.ground(site.x - 30, site.z - 8), site.z - 8)
    game.helmet.yaw, game.helmet.pitch = math.atan(30, 8), 0
    t.frames(40)
    t.screenshot("danger_ruin_heights")
    artifacts.of = of_site
  end,
}

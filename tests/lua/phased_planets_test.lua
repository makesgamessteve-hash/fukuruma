-- phased-planets spec: a world is generated in three phases. From afar, the plan (the continents); from orbit, the
-- region (the great landmarks); on the ground, every layer, in detail zones that follow the Commander and stay.
local planets = require("gen.planets")
local planet_view = require("planet_view")

local function terran() return planets.describe({ class = "terran", radius = 6e6, seed = 4242, temperature = 290 }) end

-- The rise and fall of graph g within metres of the point over (x, 1, z).
local function spread(g, radius, x, z, metres)
  local lo, hi, a = 1e9, -1e9, metres / radius
  for i = -3, 3 do
    for j = -3, 3 do
      local v = g:eval(x + i / 3 * a, 1, z + j / 3 * a)
      lo, hi = math.min(lo, v), math.max(hi, v)
    end
  end
  return hi - lo
end

local function phases(chosen)
  local n = { 0, 0, 0 }
  for _, c in ipairs(chosen) do n[c.phase] = n[c.phase] + 1 end
  return n
end

return {
  ["the coarser phases leave layers out at their mean, so they lie where the ground does on average"] = function()
    for name, node in pairs({ ridged = { "ridged", frequency = 500, octaves = 3, seed = 903 },
      canyon = { "smooth", { "abs", { "fbm", frequency = 200, octaves = 2, seed = 905 } }, edge0 = 0.16, edge1 = 0 } }) do
      local g, sum = fk.noise.graph({ nodes = { o = node }, output = "o" }, 1), 0
      for i = 1, 4000 do
        local z = 1 - 2 * (i - 0.5) / 4000
        local r, a = math.sqrt(1 - z * z), i * 2.399963
        sum = sum + g:eval(r * math.cos(a), z, r * math.sin(a))
      end
      assert(math.abs(sum / 4000 - planets.MEAN[name]) < 0.02, name .. ": " .. sum / 4000)
    end
    local d = terran()
    assert(d.phased and #d.zones == 0, "a rocky world is phased, its ground's detail not started")
    local gas = planets.describe({ class = "gas_giant", radius = 7e7, seed = 1, temperature = 120 })
    assert(not gas.phased, "a giant has no ground")
  end,
  ["from orbit only the plan and the region; on the ground, the detail, in zones that stay"] = function()
    local d = terran()
    local v = planet_view.new(d, 0)
    local q = { 0, 0, 0, 1 }
    local function look_from(height)
      local cam = { 0, 6e6 + d.surface:height(0, 1, 0) + height, 0 }
      v:draw({ -cam[1], -cam[2], -cam[3] }, q, 300, true, { eye = { 0, 0, 0 }, look = { { 0, -1, 0 }, 1.2 } })
      return phases(v:select(cam, 300, true, { { 0, -1, 0 }, 1.2 }))
    end
    local orbit = look_from(4e5) -- (the Space Station's height)
    assert(orbit[3] == 0 and orbit[1] + orbit[2] > 0 and #d.zones == 0, "from orbit: no ground detail")
    local ground = look_from(3)
    assert(ground[3] > 0 and #d.zones == 1, "on the ground: the detail, in the zone around the Commander")
    local z = d.zones[1]
    assert(z.reach == planet_view.ZONE and math.abs(z.dir[2] - 1) < 1e-9)
    look_from(500)
    assert(#d.zones == 1, "nearby: the same zone")
    assert(planet_view.zone(d, { 1, 0, 0 }) ~= z and #d.zones == 2, "far away: a new zone")
    assert(planet_view.zone(d, { 0, 1, 0 }) == z and #d.zones == 2, "back again: the zone is still there")
  end,
  ["the landing site's detail is planned as soon as the site is chosen"] = function()
    local game, sim = require("main"), require("fk.sim")
    sim.reset()
    require("fk.actions").reset()
    game.init()
    sim.step(game)
    local g = require("universe").ground()
    assert(g and g.desc.phased and #g.desc.zones >= 1, "a zone round the site")
    local z = g.desc.zones[1]
    assert(math.abs(z.dir[1] * g.up[1] + z.dir[2] * g.up[2] + z.dir[3] * g.up[3] - 1) < 1e-9, "centred on the site")
  end,
  ["the region keeps the great landmarks, the ground adds the hills"] = function()
    local body = { class = "terran", radius = 6e6, seed = 4242, temperature = 290 }
    local d = planets.describe(body)
    assert(d.surface, "built")
    -- graphs as describe builds them, evaluated directly: the region is smooth within 2 km, the ground is not
    local r = planets.recipes.terran(fk.rng("planet", body.seed), body)
    local full, _, phased = planets.with_terrain(r, body)
    local function graph(nodes) return fk.noise.graph({ nodes = nodes, output = "height" }, body.seed) end
    local g_full, g_region, g_plan = graph(full), graph(phased.region), graph(phased.plan)
    local rough_full, rough_region, rough_plan, region60 = 0, 0, 0, 0
    for i = 0, 15 do
      local x, z = (i % 4) * 0.2 - 0.3, (i // 4) * 0.2 - 0.3
      rough_full = rough_full + spread(g_full, 6e6, x, z, 2000)
      rough_region = rough_region + spread(g_region, 6e6, x, z, 2000)
      rough_plan = rough_plan + spread(g_plan, 6e6, x, z, 60000)
      region60 = region60 + spread(g_region, 6e6, x, z, 60000)
    end
    assert(rough_region < rough_full * 0.75, "no hills in the region (the ranges remain): " .. rough_region .. " / " .. rough_full)
    assert(rough_plan < region60, "the plan, without the ranges, is smoother: " .. rough_plan .. " / " .. region60)
    local c = d.surface:chunk(0, 2, 1, 1, 2)
    assert(c and not pcall(d.surface.chunk, d.surface, 0, 2, 1, 1, 4), "a phase from 1 to 3")
  end,
}

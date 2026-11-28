-- rendering spec (light shafts): a misty dawn on a meadow; a low star behind a colonnade and trees sends shafts of
-- light through the fog towards the eye. The same scene without the star's shadows has no shafts.
local planets = require("gen.planets")
local terrain = require("terrain")
local scatter = require("scatter")
local mat4 = require("mat4")
local frames = require("fk.frames")
local hull = require("dolls.hull")

local function unit(v)
  local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
  return { v[1] / l, v[2] / l, v[3] / l }
end

local function ground_at(desc, radius, up)
  local c, x, z = up[2], up[3], -up[1]
  local w = 1 + c
  local n = math.sqrt(x * x + z * z + w * w)
  local to_body = { x / n, 0, z / n, w / n }
  return { desc = desc, surface = desc.surface, radius = radius, up = up, east = frames.rotate(to_body, { 1, 0, 0 }),
    north = frames.rotate(to_body, { 0, 0, 1 }), to_local = frames.conjugate(to_body),
    centre = { 0, -(radius + desc.surface:height(up[1], up[2], up[3])), 0 } }
end

local function land(desc, lat, low, high)
  for k = 0, 1023 do
    local a = k * 2 * fk.math.pi / 1024
    local d = unit({ fk.math.cos(a), lat, fk.math.sin(a) })
    local h = desc.surface:height(d[1], d[2], d[3])
    if h > low and h < high then return d end
  end
end

return scenario {
  seed = 1,
  timeout_s = 120,
  run = function(t)
    local game = require("game")
    fk.gfx.configure({ width = 480, height = 270, fill = false, supersample = 1, taa = true, shadow_cascades = 3,
      shadow_size = 1024, ao_samples = 0, max_lights = 8, hdr = true, bloom = true, dither = true, clouds = false })
    fk.gfx.palette(nil)
    local pv = require("planet_view")
    pv.REACH, pv.MAX_LEVEL, pv.PIXELS, pv.MATERIAL = nil, 20, 6, 3
    scatter.density = 1
    local terran = planets.describe({ class = "terran", radius = 6.371e6, temperature = 288, seed = 4,
      atmosphere = { gas = "n2o2", pressure = 1 } })
    local g = ground_at(terran, 6.371e6, land(terran, 0.25, 200, 900))
    local pillars = fk.gfx.mesh(hull.build((function()
      local parts = {}
      for i = -4, 4 do -- a colonnade across the view, with a lintel
        parts[#parts + 1] = { "box", at = { i * 4, 5, 0 }, size = { 1.4, 10, 1.4 }, color = { 0.5, 0.48, 0.45 } }
      end
      parts[#parts + 1] = { "box", at = { 0, 10.5, 0 }, size = { 36, 1.2, 2 }, color = { 0.45, 0.43, 0.4 } }
      return parts
    end)(), 1))
    local shadows = 3
    local ground_state, plants = {}, {}
    local sun = unit({ 0.15, 0.12, -1 }) -- low, ahead of the eye
    game.draw = function()
      fk.gfx.particles(1 / 60)
      local eye, look = { 0, 2, 26 }, unit({ 0, 0.12, -1 })
      fk.gfx.camera(mat4.look_at(eye, { eye[1] + look[1], eye[2] + look[2], eye[3] + look[3] }),
        mat4.perspective(math.rad(70), 480 / 270, 0.05, 400))
      fk.gfx.clear(0, 0, 0)
      fk.gfx.sun({ direction = sun, color = { 1, 0.78, 0.55 }, intensity = 5 })
      fk.gfx.ambient({ sky = { 0.25, 0.27, 0.32 }, ground = { 0.08, 0.08, 0.07 }, intensity = 0.6 })
      local air = g.desc.atmosphere
      fk.gfx.atmosphere({ centre = g.centre, radius = 6.371e6, top = air.top, height = air.height, rayleigh = air.rayleigh,
        mie = air.mie, absorb = air.absorb, ground = { 0.3, 0.4, 0.3 }, fog = { density = 0.012, height = 40,
        base = -g.centre[2] - 6.371e6 } })
      terrain.draw(ground_state, g, eye, look, math.atan(math.tan(math.rad(35)) * math.sqrt(1 + (480 / 270) * (480 / 270))),
        270 / (2 * math.tan(math.rad(35))), true, nil)
      scatter.draw(plants, g, eye)
      fk.gfx.draw(pillars, mat4.translation(0, -0.5, 0), { roughness = 0.9 })
    end
    t.frames(30)
    t.screenshot("showcase_shafts")
    fk.gfx.configure({ shadow_cascades = 0 })
    t.frames(5)
    t.screenshot("showcase_shafts_off")
  end,
}

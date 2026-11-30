-- Planet descriptors (planet-descriptors spec): from a generated body to what its surface, air and clouds look like.
-- Each planet class has a recipe (a noise graph), a palette and its rules (ocean, life, relief); recipes are a registry
-- that mods can extend (planets.recipe). The surface itself is built in C (fk.planet) from this.
local units = require("gen.units")

local planets = { recipes = {} }

-- def: class id -> function(rng, body) returning {nodes = noise nodes, output, relief (m), sea_level, ocean, life,
-- bands, palette, ice_latitude}
function planets.recipe(class, build) planets.recipes[class] = build end

local function grey(v) return { v, v, v } end

local EARTHLIKE = { deep = { 0.02, 0.07, 0.2 }, shallow = { 0.06, 0.25, 0.36 }, beach = { 0.76, 0.7, 0.5 },
  low = { 0.35, 0.33, 0.25 }, mid = { 0.45, 0.4, 0.33 }, high = { 0.52, 0.48, 0.44 }, peak = { 0.9, 0.92, 0.95 },
  ice = { 0.92, 0.95, 1 }, grass = { 0.25, 0.42, 0.15 }, forest = { 0.1, 0.27, 0.09 }, desert = { 0.76, 0.62, 0.4 },
  tundra = { 0.45, 0.45, 0.35 } }

local function continents(seed)
  return {
    base = { "warp", { "fbm", frequency = 1.1, octaves = 7, seed = seed }, { "fbm", frequency = 0.8, octaves = 3, seed = seed + 1 },
      strength = 0.35 },
    mountains = { "mul", { "ridged", frequency = 2.5, octaves = 6, seed = seed + 2 }, { "smooth", "base", edge0 = 0, edge1 = 0.35 } },
    height = { "add", { "scale", "base", scale = 0.7 }, { "scale", "mountains", scale = 0.5 } },
  }
end

local function cratered(seed, big)
  return {
    base = { "fbm", frequency = 1.5, octaves = 6, seed = seed },
    height = { "add", { "scale", "base", scale = 0.3 },
      { "add", { "scale", { "craters", frequency = big and 3 or 5, density = 0.7, seed = seed + 1 }, scale = 0.5 },
        { "scale", { "craters", frequency = 16, density = 0.5, seed = seed + 2 }, scale = 0.15 } } },
  }
end

planets.recipe("terran", function(rng)
  return { nodes = continents(rng:range(1, 1e6)), relief = 9000, sea_level = units.uniform(rng, -0.05, 0.1), ocean = true,
    life = true, palette = EARTHLIKE, ice_latitude = 0.82 }
end)
planets.recipe("ocean", function(rng)
  return { nodes = continents(rng:range(1, 1e6)), relief = 7000, sea_level = units.uniform(rng, 0.25, 0.4), ocean = true,
    life = true, palette = EARTHLIKE, ice_latitude = 0.85 }
end)
planets.recipe("eyeball", function(rng)
  return { nodes = continents(rng:range(1, 1e6)), relief = 7000, sea_level = 0.05, ocean = true, life = true,
    palette = EARTHLIKE, ice_latitude = 0.45 }
end)
planets.recipe("super_earth", function(rng, body)
  local living = body.temperature > 250 and body.temperature < 330
  return { nodes = continents(rng:range(1, 1e6)), relief = 6000, sea_level = 0, ocean = living, life = living,
    palette = living and EARTHLIKE or { low = { 0.55, 0.45, 0.35 }, mid = { 0.45, 0.38, 0.32 }, high = { 0.6, 0.55, 0.5 },
      peak = { 0.8, 0.78, 0.75 }, ice = { 0.9, 0.92, 0.95 } }, ice_latitude = 0.85 }
end)
planets.recipe("desert", function(rng)
  local seed = rng:range(1, 1e6)
  return { nodes = { base = { "fbm", frequency = 1.3, octaves = 6, seed = seed },
    mesas = { "terrace", "base", steps = 5, softness = 0.5 }, -- (eased risers: no sheer walls the ground texture streaks down)
    dunes = { "scale", { "ridged", frequency = 14, octaves = 2, seed = seed + 1 }, scale = 0.06 },
    height = { "add", { "blend", "base", "mesas", 0.6 }, "dunes" } }, relief = 5000,
    palette = { low = { 0.82, 0.62, 0.38 }, mid = { 0.72, 0.5, 0.31 }, high = { 0.58, 0.4, 0.28 }, peak = { 0.76, 0.66, 0.55 },
      ice = { 0.95, 0.92, 0.9 } }, ice_latitude = 0.95 }
end)
planets.recipe("lava", function(rng)
  local seed = rng:range(1, 1e6)
  return { nodes = { base = { "fbm", frequency = 1.6, octaves = 6, seed = seed },
    rifts = { "scale", { "cells", frequency = 4, edges = true, seed = seed + 1 }, scale = 1.2 },
    height = { "sub", { "scale", "base", scale = 0.5 }, { "smooth", "rifts", edge0 = 0.15, edge1 = 0 } } },
    relief = 4000, sea_level = -0.45, ocean = true,
    palette = { deep = { 1, 0.45, 0.05 }, shallow = { 1, 0.7, 0.2 }, beach = { 0.25, 0.12, 0.08 }, low = { 0.18, 0.13, 0.11 },
      mid = { 0.13, 0.1, 0.09 }, high = { 0.2, 0.16, 0.14 }, peak = { 0.32, 0.27, 0.23 }, ice = { 0.3, 0.3, 0.3 } }, ice_latitude = 2 }
end)
planets.recipe("ice", function(rng)
  local seed = rng:range(1, 1e6)
  return { nodes = { height = { "sub", { "scale", { "billow", frequency = 2, octaves = 5, seed = seed }, scale = 0.3 },
    { "scale", { "smooth", { "cells", frequency = 5, edges = true, seed = seed + 1 }, edge0 = 0.08, edge1 = 0 }, scale = 0.25 } } },
    relief = 3000, palette = { low = { 0.72, 0.8, 0.88 }, mid = { 0.85, 0.9, 0.95 }, high = { 0.93, 0.95, 0.98 },
      peak = grey(0.98), ice = grey(0.97) }, ice_latitude = 2 }
end)
planets.recipe("glacier", function(rng)
  local r = planets.recipes.ice(rng)
  r.palette.low = { 0.55, 0.7, 0.85 } -- blue cracks over the hidden ocean
  return r
end)
for class, look in pairs({ barren = { 0.42, 0.4, 0.38 }, iron = { 0.4, 0.33, 0.3 }, carbon = { 0.14, 0.13, 0.13 },
  shattered = { 0.35, 0.3, 0.28 } }) do
  planets.recipe(class, function(rng)
    local c = look
    return { nodes = cratered(rng:range(1, 1e6), class == "shattered"), relief = class == "shattered" and 15000 or 6000,
      palette = { low = { c[1] * 0.8, c[2] * 0.8, c[3] * 0.8 }, mid = c, high = { c[1] * 1.2, c[2] * 1.2, c[3] * 1.2 },
        peak = { c[1] * 1.4, c[2] * 1.4, c[3] * 1.4 }, ice = grey(0.9) }, ice_latitude = 0.95 }
  end)
end
local GIANTS = { gas_giant = { { 0.85, 0.72, 0.55 }, { 0.65, 0.48, 0.35 }, { 0.75, 0.7, 0.65 } },
  hot_jupiter = { { 0.45, 0.25, 0.18 }, { 0.3, 0.15, 0.12 }, { 0.5, 0.35, 0.3 } },
  ice_giant = { { 0.5, 0.7, 0.88 }, { 0.42, 0.6, 0.82 }, { 0.6, 0.78, 0.92 } },
  mini_neptune = { { 0.6, 0.8, 0.88 }, { 0.5, 0.7, 0.8 }, { 0.7, 0.85, 0.92 } } }
for class, c in pairs(GIANTS) do
  planets.recipe(class, function(rng)
    local seed = rng:range(1, 1e6)
    return { nodes = { turbulence = { "warp", { "fbm", frequency = 3, octaves = 4, seed = seed },
      { "fbm", frequency = 2, octaves = 2, seed = seed + 1 }, strength = 0.5 } }, relief = 0, bands = true,
      palette = { low = c[1], mid = c[2], high = c[3] } }
  end)
end

-- Air: Rayleigh scattering per metre at sea level (RGB) for 1 bar, Mie, absorption (ozone-like), scale height (m).
local AIR = {
  n2o2 = { rayleigh = { 5.8e-6, 13.5e-6, 33.1e-6 }, mie = 4e-6, absorb = { 0.65e-6, 1.88e-6, 0.08e-6 }, height = 8000 },
  n2co2 = { rayleigh = { 6.5e-6, 13e-6, 28e-6 }, mie = 6e-6, absorb = { 0, 0, 0 }, height = 9000 },
  n2 = { rayleigh = { 5.5e-6, 12.5e-6, 30e-6 }, mie = 3e-6, absorb = { 0, 0, 0 }, height = 8000 },
  co2 = { rayleigh = { 19e-6, 13.5e-6, 5.8e-6 }, mie = 12e-6, absorb = { 0, 0.5e-6, 1.5e-6 }, height = 11000 },
  sulfur = { rayleigh = { 20e-6, 18e-6, 6e-6 }, mie = 20e-6, absorb = { 0, 0.4e-6, 2.5e-6 }, height = 12000 },
  n2ch4 = { rayleigh = { 16e-6, 11e-6, 4e-6 }, mie = 25e-6, absorb = { 0, 0.3e-6, 1.2e-6 }, height = 20000 },
  co = { rayleigh = { 10e-6, 9e-6, 7e-6 }, mie = 15e-6, absorb = { 0, 0.2e-6, 0.8e-6 }, height = 10000 },
  h2he = { rayleigh = { 4e-6, 9e-6, 22e-6 }, mie = 3e-6, absorb = { 0.5e-6, 0.2e-6, 0 }, height = 27000 },
}
planets.AIR = AIR

local CLOUDY = { terran = 0.5, ocean = 0.6, eyeball = 0.45, super_earth = 0.35, glacier = 0.25, desert = 0.06, lava = 0.25 }

-- Local relief (varied-terrain spec). The recipes shape continents hundreds of kilometres across, so on the ground
-- every world looked flat. These layers add, in metres (the same scales on every world size): hills about 3 km across
-- (twice as high in rugged regions), valleys and ridges about 12 km across (five times as high in rugged regions) and,
-- only in rugged regions (about a third of the land), mountain ranges about 60 km across; per class canyons, dunes or small craters. They fade out at the shore, so coasts and seas keep their
-- shape. A recipe sets terrain = {...} to change the amounts, or terrain = false for none.
planets.TERRAIN = {
  default = { hills = 70, ridges = 220, ranges = 2200 },
  terran = { hills = 80, ridges = 250, ranges = 3000 }, ocean = { hills = 70, ridges = 220, ranges = 2600 },
  eyeball = { hills = 80, ridges = 250, ranges = 2800 }, super_earth = { hills = 90, ridges = 280, ranges = 3400 },
  desert = { hills = 50, ridges = 220, ranges = 2200, canyons = 260, dunes = 12 },
  ice = { hills = 40, ridges = 180, ranges = 1800 }, glacier = { hills = 40, ridges = 180, ranges = 1800 },
  lava = { hills = 50, ridges = 220, ranges = 2000 },
  barren = { hills = 50, ridges = 250, ranges = 2200, craters = 140 }, iron = { hills = 50, ridges = 250, ranges = 2200, craters = 140 },
  carbon = { hills = 50, ridges = 250, ranges = 2200, craters = 140 }, shattered = { hills = 60, ridges = 320, ranges = 3200, craters = 200 },
}

-- The recipe's nodes with the local relief added: the nodes, and how many metres the relief can add at most.
function planets.with_terrain(r, body)
  local t = r.terrain
  if t == nil then t = planets.TERRAIN[body.class] or planets.TERRAIN.default end
  if r.bands or not t or r.relief <= 0 or body.radius < 5e5 then return r.nodes, 0 end -- (comets and moonlets: their own shapes)
  local function f(metres) return body.radius / metres end -- noise frequency for features this many metres across
  local function m(metres) return metres / r.relief end -- metres in the height graph's units
  local n = {}
  for k, v in pairs(r.nodes) do n[k] = v end
  n.terrain_continents, n.height = n.height, nil
  n.terrain_rugged = { "smooth", { "fbm", frequency = f(900e3), octaves = 2, seed = 901 }, edge0 = 0.1, edge1 = 0.45 }
  n.terrain_land = r.ocean and { "smooth", "terrain_continents", edge0 = r.sea_level or 0, edge1 = (r.sea_level or 0) + m(150) }
    or { "const", value = 1 }
  -- Each layer's noise, with the phase from which it is drawn (phased-planets spec): from afar (1) only the continents,
  -- from orbit (2) the great landmarks too (ranges, canyons), on the ground (3) every layer. A layer left out stands at
  -- its mean (MEAN), so the coarser phases lie where the full ground does on average.
  local function layer(noise, phase, mean, phases)
    return phases >= phase and noise or { "const", value = mean }
  end
  local function build(phases)
    local layers = {
      { "mul", { "scale", layer({ "fbm", frequency = f(3000), octaves = 3, seed = 902 }, 3, 0, phases), scale = m(t.hills or 0) }, { "scale", "terrain_rugged", bias = 1 } },
      { "mul", { "scale", layer({ "ridged", frequency = f(12e3), octaves = 3, seed = 903 }, 3, planets.MEAN.ridged, phases), scale = m(t.ridges or 0) }, { "scale", "terrain_rugged", scale = 4, bias = 1 } },
      { "mul", { "scale", layer({ "ridged", frequency = f(60e3), octaves = 3, seed = 904 }, 2, planets.MEAN.ridged, phases), scale = m(t.ranges or 0) }, "terrain_rugged" },
    }
    if t.canyons then
      layers[#layers + 1] = { "mul", { "scale", layer({ "smooth", { "abs", { "fbm", frequency = f(30e3), octaves = 2, seed = 905 } }, edge0 = 0.16, edge1 = 0 }, 2, planets.MEAN.canyon, phases),
        scale = -m(t.canyons) }, "terrain_rugged" }
    end
    if t.dunes then layers[#layers + 1] = { "scale", layer({ "ridged", frequency = f(400), octaves = 2, seed = 906 }, 3, planets.MEAN.ridged, phases), scale = m(t.dunes) } end
    if t.craters then layers[#layers + 1] = { "scale", layer({ "craters", frequency = f(8000), density = 0.5, seed = 907 }, 3, 0, phases), scale = m(t.craters) } end
    local sum = layers[1]
    for i = 2, #layers do sum = { "add", sum, layers[i] } end
    local g = {}
    for k, v in pairs(n) do g[k] = v end
    g.terrain_local = sum
    g.height = { "add", "terrain_continents", { "mul", "terrain_local", "terrain_land" } }
    return g
  end
  local full = build(3)
  return full, (t.hills or 0) * 2 + (t.ridges or 0) * 5 + (t.ranges or 0) + (t.dunes or 0) + (t.craters or 0) * 0.3, -- (canyons only cut down)
    { plan = build(1), region = build(2) }
end

-- The mean of each kind of noise over the sphere (measured: tests/lua/phased_planets_test.lua checks them), where a
-- coarser phase leaves a layer out.
planets.MEAN = { ridged = 0.633, canyon = 0.298 }

-- The descriptor of a body: its surface (an fk.planet), air optics, clouds and colour grading. Same body, same result.
function planets.describe(body)
  local rng = fk.rng("planet", body.seed)
  local build = planets.recipes[body.class] or planets.recipes.barren
  local r = build(rng, body)
  local seed = rng:range(1, 1e6)
  local nodes, added, phased = planets.with_terrain(r, body)
  local def = { radius = body.radius, relief = r.relief, sea_level = r.sea_level or 0, ocean = r.ocean, life = r.life,
    bands = r.bands, temperature = body.temperature, ice_latitude = r.ice_latitude or 0.9, palette = r.palette,
    height = fk.noise.graph({ nodes = nodes, output = r.bands and "turbulence" or "height" }, body.seed) }
  if phased then -- the coarser phases' graphs (phased-planets spec)
    def.plan = fk.noise.graph({ nodes = phased.plan, output = "height" }, body.seed)
    def.region = fk.noise.graph({ nodes = phased.region, output = "height" }, body.seed)
  end
  if r.life then
    def.moisture = fk.noise.graph({ nodes = { m = { "fbm", frequency = 1.7, octaves = 4, seed = seed } }, output = "m" }, body.seed)
  end
  local air = body.atmosphere
  local cloud = air and CLOUDY[body.class]
  if cloud then
    def.clouds = fk.noise.graph({ nodes = { c = { "warp", { "fbm", frequency = 2.5, octaves = 5, seed = seed + 1 },
      { "fbm", frequency = 1.5, octaves = 2, seed = seed + 2 }, strength = 0.4 } }, output = "c" }, body.seed)
    def.cloud_cover = cloud
  end
  local d = { class = body.class, radius = body.radius, relief = r.relief + added, surface = fk.planet.new(def), bands = r.bands, -- (relief: the highest the ground can rise)
    rings = body.rings, cloud_cover = def.cloud_cover, ocean = r.ocean, phased = phased ~= nil,
    zones = {} } -- (the ground's detail zones: planet_view.lua adds them where the Commander goes)
  if air then
    local o = AIR[air.gas] or AIR.n2
    local p = math.min(air.pressure, 50) -- deeper air than that looks the same from outside
    d.atmosphere = { gas = air.gas, pressure = air.pressure, height = o.height,
      rayleigh = { o.rayleigh[1] * p, o.rayleigh[2] * p, o.rayleigh[3] * p }, mie = o.mie * p,
      absorb = { o.absorb[1] * p, o.absorb[2] * p, o.absorb[3] * p }, top = body.radius + o.height * 8 }
  end
  d.grading = { saturation = r.life and 1.1 or 0.95, contrast = 1.05 }
  return d
end

return planets

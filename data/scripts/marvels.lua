-- Marvels on the ground (ground-marvels spec). Eight of the Wonder Director's marvels (gen/wonders.lua) are places on
-- the worlds that hold them, not only names on the map: a site 0.7 to 1.8 km from the landing site, on the sensors,
-- drawn from the seed, each with a danger and a reward:
--   crystal forest: spires that cut a suit that runs among them; crystal to break off
--   glass desert: fused glass that throws the sun's heat back up (power); glass, sold as crystal
--   floating islands: rock hanging in the air, a fall of loose stone under them; a cache the Survey left
--   geyser fields: vents that erupt now and then (stand clear); a sample of the deep water
--   ice cathedrals: spires of ice in a cold that drains the suit's power; an echo of the Makers (exotic)
--   fungal network: glowing caps whose spores load the filter; a sample of the network
--   the city's ruins: tower stumps of a planet-wide city where walls still fall; salvage and an artifact for the codex
--   an alien Jump Ship's wreck: a hull of the Makers, nested dolls and all, that still sparks; its salvage
-- The danger works while the Commander walks inside its radius; the reward is taken once, on the first visit, and the
-- marvel goes into the codex. Registry: mods add with marvels.register. Simulation: the sites follow from the world's
-- key; what was taken is kept in the sensors' state.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")
local S = require("strings").t

local marvels = { list = {}, by_id = {} }

marvels.DISTANCE = { 700, 1800 } -- metres from the landing site
marvels.EVERY = 1                -- seconds between a danger's bites

-- def: id (the wonder's), name, signature, radius (metres), danger = function(ctx) (each second inside; ctx: {hurt,
-- d (metres from the centre), moving, now (seconds), site}), reward = {goods, samples, credits, codex}, look (what
-- marvels.draw builds: "crystals", "glass", "islands", "geysers", "ice", "fungi", "city", "wreck").
function marvels.register(def)
  assert(def.id and def.radius and def.look, "a ground marvel needs an id, a radius and a look")
  marvels.list[#marvels.list + 1] = def
  marvels.by_id[def.id] = def
  sensors.HAZARDS["marvel_" .. def.id] = { signature = def.signature, size = { def.radius, def.radius }, stealth = 0, name = def.name }
end

-- When a geyser of a site erupts: every 20 s for 4 s, each vent at its own phase.
function marvels.erupting(site, vent, now)
  return (now + vent * 3.7 + site.x * 0.01) % 20 < 4
end

local function power(amount) local s = require("survival").state() s.power = math.max(0, s.power - amount) end
local function filter(amount) local s = require("survival").state() s.filter = math.max(0, s.filter - amount) end

marvels.register({ id = "crystal_forest", name = "CRYSTAL FOREST", signature = "exotic", radius = 70, look = "crystals",
  danger = function(c) if c.moving then c.hurt(0.03) end end, reward = { goods = { crystal = 3 } } })
marvels.register({ id = "glass_desert", name = "GLASS DESERT", signature = "thermal", radius = 90, look = "glass",
  danger = function() power(0.01) end, reward = { goods = { crystal = 2 } } })
marvels.register({ id = "floating_islands", name = "FLOATING ISLANDS", signature = "seismic", radius = 110, look = "islands",
  danger = function(c) if math.floor(c.now) % 7 == 0 then c.hurt(0.03) end end, reward = { credits = 120 } })
marvels.register({ id = "geyser_fields", name = "GEYSER FIELD", signature = "thermal", radius = 60, look = "geysers",
  danger = function(c)
    for v, p in ipairs(marvels.vents(c.site)) do
      local dx, dz = c.x - p[1], c.z - p[2]
      if dx * dx + dz * dz < 36 and marvels.erupting(c.site, v, c.now) then c.hurt(0.12) end
    end
  end, reward = { samples = { vent = 1 } } })
marvels.register({ id = "ice_cathedrals", name = "ICE CATHEDRALS", signature = "thermal", radius = 90, look = "ice",
  danger = function() power(0.015) end, reward = { samples = { exotic = 1 } } })
marvels.register({ id = "fungal_network", name = "FUNGAL NETWORK", signature = "bio", radius = 70, look = "fungi",
  danger = function() filter(0.03) end, reward = { samples = { grazer = 1 } } })
marvels.register({ id = "city_ruins", name = "RUINED CITY", signature = "EM", radius = 140, look = "city",
  danger = function(c) if math.floor(c.now) % 9 == 0 then c.hurt(0.04) end end, reward = { goods = { tools = 2, ore = 2 }, codex = true } })
marvels.register({ id = "jump_ship_wreck", name = "MAKERS' WRECK", signature = "exotic", radius = 160, look = "wreck",
  danger = function(c) if math.floor(c.now) % 5 == 0 then c.hurt(0.02) end end, reward = { goods = { ore = 4, tools = 3 }, credits = 200, codex = true } })

marvels.register({ id = "singing_dunes", name = "SINGING DUNES", signature = "seismic", radius = 120, look = "dunes",
  danger = function() power(0.008) end, reward = { samples = { vent = 1 }, credits = 60 } }) -- (their hum drains the suit's cells)
marvels.register({ id = "mercury_lakes", name = "MERCURY LAKES", signature = "chemical", radius = 80, look = "mercury",
  danger = function() filter(0.04) end, reward = { goods = { crystal = 2, ore = 2 } } })
marvels.register({ id = "hollow_caves", name = "CAVE MOUTHS", signature = "seismic", radius = 70, look = "caves",
  danger = function(c) if math.floor(c.now) % 6 == 0 then c.hurt(0.04) end end, reward = { goods = { ore = 4 }, samples = { radiation = 1 } } })

-- The ground marvels of the world the range is at, for world key: {{id, x, z, key}}, placed from the key.
function marvels.sites(key)
  local v = require("universe").view()
  local b = v.sys and v.place and v.sys.bodies[v.place]
  local out = {}
  for _, id in ipairs(b and b.marvels or {}) do
    if marvels.by_id[id] then
      local rng = fk.rng("marvel-site", key, id)
      local x, z
      for _ = 1, 12 do -- on dry land where the world has any near the site (lakes and seas lie at or under 0)
        local r = marvels.DISTANCE[1] + rng:float() * (marvels.DISTANCE[2] - marvels.DISTANCE[1])
        local a = rng:float() * 2 * math.pi
        x, z = r * fk.math.cos(a), r * fk.math.sin(a)
        if chain.ground(x, z) > 3 then break end
      end
      out[#out + 1] = { id = id, x = x, z = z, key = key }
    end
  end
  return out
end

-- A geyser field's vents: {{x, z}}, around its site.
function marvels.vents(site)
  local rng, out = fk.rng("geysers", site.key, site.id), {}
  for i = 1, 7 do
    local a, r = rng:float() * 2 * math.pi, 8 + rng:float() * 40
    out[i] = { site.x + r * fk.math.cos(a), site.z + r * fk.math.sin(a) }
  end
  return out
end

-- Adds the world's ground marvels to its hazards (a sensors.world_hooks entry): the sensors find them.
function marvels.populate(key, list, next_id)
  for _, s in ipairs(marvels.sites(key)) do
    local def = marvels.by_id[s.id]
    list[#list + 1] = { id = next_id(), kind = "marvel_" .. s.id, x = s.x, z = s.z, hx = s.x, hz = s.z, size = def.radius, phase = 0 }
  end
end

local function taken()
  local s = sensors.state()
  s.marvels = s.marvels or {} -- (kept with the sensors' state: what each world's marvels gave)
  return s.marvels
end

-- Whether the reward of site was taken.
function marvels.taken(site) return taken()[site.key .. "#" .. site.id] == true end

local function reward(site, def)
  local e, r = require("economy").state(), def.reward
  for k, n in pairs(r.goods or {}) do e.goods[k] = (e.goods[k] or 0) + n end
  for k, n in pairs(r.samples or {}) do e.samples[k] = (e.samples[k] or 0) + n end
  e.credits = e.credits + (r.credits or 0)
  local found = require("survival").state().found
  found.marvels = found.marvels or {}
  found.marvels[def.id] = true
  if r.codex then found.artifacts[site.key .. "#" .. def.id] = true end
  taken()[site.key .. "#" .. site.id] = true
  require("crews").deed("marvel")
  sim.emit("story", { text = S("marvel.found", def.name) })
  sim.emit("marvel", { position = { site.x, chain.ground(site.x, site.z), site.z }, id = def.id, strength = 0.8 })
end

-- Each tick (on foot): the reward on a first visit, the danger every second inside the radius.
function marvels.tick(hurt)
  local key = sensors.state().world
  if not key or not chain.on_foot() then return end
  local p = chain.suit()
  local every = math.floor(marvels.EVERY / sim.dt)
  local moving = (p.vx or 0) * (p.vx or 0) + (p.vz or 0) * (p.vz or 0) > 9 -- (faster than a walk)
  for _, site in ipairs(marvels.sites(key)) do
    local def = marvels.by_id[site.id]
    local dx, dz = p.x - site.x, p.z - site.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < def.radius then
      if not marvels.taken(site) then reward(site, def) end
      if sim.tick % every == 0 then
        def.danger({ hurt = hurt, d = d, moving = moving, now = sim.tick * sim.dt, site = site, x = p.x, z = p.z })
      end
    end
  end
end

function marvels.install()
  for _, f in ipairs(sensors.world_hooks) do if f == marvels.populate then return end end
  sensors.world_hooks[#sensors.world_hooks + 1] = marvels.populate
end

-- Presentation -----------------------------------------------------------------------------------------------------

local CRYSTAL, CRYSTAL2, GLASS, ROCK = { 0.45, 0.85, 1 }, { 0.75, 0.5, 1 }, { 0.55, 0.75, 0.6 }, { 0.62, 0.56, 0.5 }
local ICE, CAP, STONE, HULL = { 0.85, 0.92, 1 }, { 0.3, 0.95, 0.75 }, { 0.55, 0.54, 0.53 }, { 0.7, 0.71, 0.74 } -- (STONE lifted; HULL: the Jump Ship's white, weathered)

-- The parts of a site's look, in metres round its centre, each standing on the ground there (ground(x, z): height
-- over the centre's). Returns parts, glowing parts.
function marvels.parts(site, ground)
  local def = marvels.by_id[site.id]
  local rng = fk.rng("marvel-look", site.key, site.id)
  local p, g = {}, {}
  local function spot(r)
    local a, d = rng:float() * 2 * math.pi, r * math.sqrt(rng:float())
    local x, z = d * fk.math.cos(a), d * fk.math.sin(a)
    return x, ground(x, z), z
  end
  local look = def.look
  if look == "crystals" then
    for _ = 1, 46 do
      local x, y, z = spot(def.radius)
      local h, w = 4 + rng:float() * 22, 0.8 + rng:float() * 2.4
      local part = { "taper", at = { x, y + h / 2, z }, size = { w, h, w }, top = { 0.05, 0.05 }, color = rng:chance(0.5) and CRYSTAL or CRYSTAL2 }
      if rng:chance(0.3) then g[#g + 1] = part else p[#p + 1] = part end
    end
  elseif look == "glass" then
    for _ = 1, 70 do
      local x, y, z = spot(def.radius)
      local s = 3 + rng:float() * 9
      p[#p + 1] = { "box", at = { x, y + 0.05 + rng:float() * 0.3, z }, size = { s, 0.2, s * (0.5 + rng:float()) }, color = GLASS }
    end
  elseif look == "islands" then
    for _ = 1, 7 do
      local x, y, z = spot(def.radius * 0.8)
      local s, up = 12 + rng:float() * 30, 30 + rng:float() * 90
      -- a rock hanging point down, its flat top grassed, trees on it, a waterfall of dust off one edge
      p[#p + 1] = { "taper", at = { x, y + up - s * 0.45, z }, size = { s * 0.3, s * 0.9, s * 0.3 }, top = { 3.4, 3.4 }, color = ROCK }
      p[#p + 1] = { "box", at = { x, y + up + 0.4, z }, size = { s, 0.8, s }, color = { 0.32, 0.52, 0.26 } }
      for _ = 1, 4 do
        local tx, tz = x + (rng:float() - 0.5) * s * 0.6, z + (rng:float() - 0.5) * s * 0.6
        p[#p + 1] = { "taper", at = { tx, y + up + 4, tz }, size = { 2.5, 6.5, 2.5 }, top = { 0.1, 0.1 }, color = { 0.2, 0.42, 0.22 } }
      end
      g[#g + 1] = { "box", at = { x + s * 0.5, y + up - s * 0.6, z }, size = { 0.6, s * 1.2, 2 }, color = { 0.25, 0.22, 0.2 } } -- (sunlit dust falling)
      for _ = 1, 4 do -- the loose stone that falls under them
        local rx, ry, rz = x + (rng:float() - 0.5) * s, ground(x, z), z + (rng:float() - 0.5) * s
        p[#p + 1] = { "box", at = { rx, ry + 0.6, rz }, size = { 1.5, 1.2, 1.3 }, color = ROCK }
      end
    end
  elseif look == "geysers" then
    for _, v in ipairs(marvels.vents(site)) do
      local x, z = v[1] - site.x, v[2] - site.z
      local y = ground(x, z)
      p[#p + 1] = { "lathe", axis = "y", at = { x, y, z }, stations = { { 0, 9 }, { 1.2, 6 }, { 3, 2.4 }, { 3.4, 1.4 } }, sides = 14, color = { 0.78, 0.68, 0.5 } }
      p[#p + 1] = { "lathe", axis = "y", at = { x, y + 0.05, z }, stations = { { 0, 14 }, { 0.3, 13 } }, sides = 16, color = { 0.85, 0.55, 0.25 } } -- (mineral crust)
      g[#g + 1] = { "lathe", axis = "y", at = { x, y + 3.42, z }, stations = { { 0, 1.4 }, { 0.02, 1.4 } }, sides = 12, color = { 0.4, 0.8, 0.9 } }
    end
  elseif look == "ice" then
    for _ = 1, 18 do
      local x, y, z = spot(def.radius)
      local h, w = 15 + rng:float() * 55, 3 + rng:float() * 6
      p[#p + 1] = { "taper", at = { x, y + h / 2, z }, size = { w, h, w }, top = { 0.15, 0.15 }, color = ICE }
      if rng:chance(0.4) then p[#p + 1] = { "box", at = { x + w, y + h * 0.6, z }, size = { w * 2, w * 0.4, w * 0.5 }, color = ICE } end
    end
  elseif look == "fungi" then
    for _ = 1, 44 do
      local x, y, z = spot(def.radius)
      local h, r = 1.5 + rng:float() * 6, 1 + rng:float() * 3
      p[#p + 1] = { "strut", from = { x, y, z }, to = { x, y + h, z }, size = { r * 0.25, r * 0.25 }, color = { 0.8, 0.78, 0.7 } }
      g[#g + 1] = { "lathe", axis = "y", at = { x, y + h, z }, stations = { { 0, r }, { r * 0.35, r * 0.8 }, { r * 0.6, 0.05 } }, sides = 10, color = CAP }
    end
  elseif look == "city" then
    for i = -3, 3 do
      for k = -3, 3 do
        if rng:chance(0.75) then
          local x, z = i * 38 + (rng:float() - 0.5) * 8, k * 38 + (rng:float() - 0.5) * 8
          local y, h, w = ground(x, z), 6 + rng:float() * rng:float() * 70, 12 + rng:float() * 14
          p[#p + 1] = { "box", at = { x, y + h / 2, z }, size = { w, h, w }, color = STONE }
          if rng:chance(0.5) then p[#p + 1] = { "box", at = { x + w * 0.7, y + 1, z }, size = { w * 0.6, 2, w * 0.5 }, color = STONE } end
          if h > 25 then
            for f = 1, math.floor(h / 6) do -- its dead windows, a few still lit
              local part = { "box", at = { x - w / 2 - 0.05, y + f * 5, z }, size = { 0.1, 1.4, w * 0.7 }, color = { 0.95, 0.7, 0.35 } }
              if rng:chance(0.15) then g[#g + 1] = part else part.color = require("look").GLASS p[#p + 1] = part end
            end
          end
        end
      end
    end
  elseif look == "dunes" then -- long crescent ridges of pale sand, combed by the wind
    for i = -4, 4 do
      local x, z = i * 26 + (rng:float() - 0.5) * 10, (rng:float() - 0.5) * 60
      local y, h, w = ground(x, z), 12 + rng:float() * 14, 70 + rng:float() * 50
      p[#p + 1] = { "taper", at = { x, y + h / 2 - 1, z }, size = { 18, h, w }, top = { 0.15, 0.9 }, shift = { 0.3, 0 }, color = { 0.86, 0.72, 0.5 } }
    end
  elseif look == "mercury" then -- mirror pools of liquid metal in a crust of red rock
    for _ = 1, 9 do
      local x, y, z = spot(def.radius)
      local r = 8 + rng:float() * 16
      p[#p + 1] = { "lathe", axis = "y", at = { x, y - 0.4, z }, stations = { { 0, r + 3 }, { 0.6, r + 2 } }, sides = 18, color = { 0.45, 0.18, 0.12 } }
      p[#p + 1] = { "lathe", axis = "y", at = { x, y + 0.22, z }, stations = { { 0, r }, { 0.02, r } }, sides = 18, color = { 0.82, 0.84, 0.88 }, mirror_pool = true }
    end
  elseif look == "caves" then -- dark mouths in rock outcrops, scree before them
    for _ = 1, 6 do
      local x, y, z = spot(def.radius)
      local s = 10 + rng:float() * 14
      p[#p + 1] = { "lathe", axis = "y", at = { x, y - 1, z }, stations = { { 0, s }, { s * 0.35, s * 0.85 }, { s * 0.6, s * 0.5 }, { s * 0.75, 0.5 } },
        sides = 7, cap = true, color = require("look").lift({ 0.42, 0.38, 0.34 }) } -- (a rough mound of rock)
      for _, d in ipairs({ { 0, -1 }, { -1, 0 }, { 1, 0.3 } }) do -- mouths on its sides, dark
        p[#p + 1] = { "box", at = { x + d[1] * s * 0.78, y + s * 0.18, z + d[2] * s * 0.78 }, size = { d[2] ~= 0 and s * 0.45 or 0.6, s * 0.35, d[2] ~= 0 and 0.6 or s * 0.45 },
          color = { 0.02, 0.02, 0.03 } }
      end
      for k = 1, 4 do
        p[#p + 1] = { "box", at = { x + (rng:float() - 0.5) * s, y + 0.4, z - s * 0.7 - k }, size = { 1.2, 0.8, 1 }, color = { 0.45, 0.4, 0.36 } }
      end
    end
  elseif look == "wreck" then -- the Makers' Jump Ship, 520 m of it, nose down in the ground
    local def_js = require("dolls").by_id.jump_ship
    for _, part in ipairs(def_js.hull) do
      local q = {}
      for k, v in pairs(part) do q[k] = v end
      q.color = part.glow and { 0.25, 0.5, 0.6 } or HULL
      if part.glow then g[#g + 1] = q else p[#p + 1] = q end
    end
    p.scale, g.scale = 520, 520
  end
  return p, g
end

-- Draws the ground marvels within sight of eye. state: cache of meshes by site.
function marvels.draw(state, eye, now)
  local key = sensors.state().world
  if not key then return 0 end
  local hull, mat4 = require("dolls.hull"), require("mat4")
  local n = 0
  for _, site in ipairs(marvels.sites(key)) do
    local dx, dz = site.x - eye[1], site.z - eye[3]
    if dx * dx + dz * dz < 3000 * 3000 then
      local k = site.key .. "#" .. site.id
      if not state[k] then
        local base = chain.ground(site.x, site.z)
        local parts, glow = marvels.parts(site, function(x, z) return chain.ground(site.x + x, site.z + z) - base end)
        local s = parts.scale or 1
        parts.scale, glow.scale = nil, nil
        local m = hull.build(parts, s)
        local gm = hull.build(glow, s)
        state[k] = { mesh = #m.indices > 0 and fk.gfx.mesh(m) or false, glow = #gm.indices > 0 and fk.gfx.mesh(gm) or false, base = base,
          wreck = s > 1 }
      end
      local e = state[k]
      local at = mat4.translation(site.x, e.base, site.z)
      if e.wreck then -- (nose down, half buried, on its side)
        at = mat4.multiply(mat4.translation(site.x, e.base + 40, site.z), mat4.multiply(mat4.rotation_y(0.7), mat4.rotation_x(0.45)))
      end
      local shiny = site.id == "glass_desert" or site.id == "mercury_lakes"
      if e.mesh then fk.gfx.draw(e.mesh, at, { roughness = shiny and 0.05 or 0.55, metalness = (site.id == "jump_ship_wreck" or site.id == "mercury_lakes") and 0.7 or 0.1 }) end
      if e.glow then fk.gfx.draw(e.glow, at, { emission = { 3, 3, 3 }, emissive_colors = true }) end
      if site.id == "geyser_fields" then -- the eruptions (presentation: the danger is in marvels.tick)
        for v, p in ipairs(marvels.vents(site)) do
          if marvels.erupting(site, v, now) then
            fk.gfx.emit({ count = 14, position = { p[1], chain.ground(p[1], p[2]) + 3.5, p[2] }, radius = 1.2, direction = { 0, 1, 0 },
              spread = 0.12, speed_min = 22, speed_max = 34, life_min = 1.5, life_max = 2.8, size = 1.6, size_end = 6,
              color = { 0.95, 0.97, 1 }, alpha = 0.8, alpha_end = 0 })
          end
        end
      end
      n = n + 1
    end
  end
  return n
end

return marvels

-- Dangers (danger-and-variety spec, M20): what makes a world dangerous beyond its sinkholes, gas and predators.
--   weather that hurts: lightning strikes near the suit in a storm; a sandstorm loads the filter; snow drains power;
--   micro-swarms: clouds of tiny things that only the Exosuit's sensors resolve, drifting about; they eat at a suit;
--   snappers: carnivorous plants, still and half hidden, that bite whatever walks into reach;
--   behemoths: megafauna the size of a Walker, roaming far; they trample the dolls on the ground and anyone on foot.
-- Each world's swarms, snappers and behemoths are its hazards (a sensors.world_hooks entry), out beyond the landing
-- site, more of them the farther its star from Harbour's (universe.tier); their effects are checked every second (simulation). Drawing them is presentation.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")

local dangers = {}

dangers.SWARM = { reach = 6, harm = 0.02, filter = 0.03 }
dangers.SNAPPER = { reach = 2.6, harm = 0.08 }
dangers.BEHEMOTH = { harm = 0.3, damage = 0.08, every = 5 }
dangers.BOLT = { odds = 30, near = 25, deadly = 10, harm = 0.25 }
-- How many of each a world has by its star's tier (universe.tier): swarms, snapper beds of three, behemoths.
dangers.DENSITY = { swarms = { 1, 2, 3, 4, 6 }, beds = { 2, 3, 4, 5, 6 }, behemoths = { 0, 0, 1, 1, 2 } }

sensors.HAZARDS.swarm = { signature = "bio", size = { 0.01, 0.05 }, stealth = 0.3, hostile = true, roam = 90, name = "MICRO-SWARM" }
sensors.HAZARDS.snapper = { signature = "bio", size = { 2, 4 }, stealth = 0.7, name = "SNAPPER" }
sensors.HAZARDS.behemoth = { signature = "seismic", size = { 30, 60 }, stealth = 0.1, hostile = true, roam = 700, name = "BEHEMOTH" }

-- Adds world key's swarms, snappers and behemoths (beyond 300 m of the landing site), as many as its tier says.
function dangers.populate(key, list, next_id, tier)
  tier = tier or require("universe").tier_here()
  local rng = fk.rng("dangers", key)
  local function add(kind, r0, r1)
    local def = sensors.HAZARDS[kind]
    local r, a = r0 + rng:float() * (r1 - r0), rng:float() * 2 * math.pi
    local x, z = r * fk.math.cos(a), r * fk.math.sin(a)
    list[#list + 1] = { id = next_id(), kind = kind, x = x, z = z, hx = x, hz = z, phase = rng:float() * 2 * math.pi,
      size = def.size[1] + rng:float() * (def.size[2] - def.size[1]) }
  end
  for _ = 1, dangers.DENSITY.swarms[tier] do add("swarm", 300, 2500) end
  for _ = 1, dangers.DENSITY.beds[tier] do -- snappers grow in beds of three
    local before = #list
    add("snapper", 300, 2500)
    local bed = list[before + 1]
    for k = 1, 2 do
      add("snapper", 0, 0)
      local p = list[#list]
      p.x, p.z = bed.x + (k * 7 % 9) - 4, bed.z + (k * 5 % 9) - 4
      p.hx, p.hz = p.x, p.z
    end
  end
  for _ = 1, dangers.DENSITY.behemoths[tier] do add("behemoth", 2500, 6000) end
end

local function suit() local s = require("survival").state() return s end

-- The weather's bite on a suit outside (strength 0..1 of kind), once a second.
local function weather_bite(kind, strength, hurt, key, second)
  local s = suit()
  if kind == "sandstorm" then s.filter = math.max(0, s.filter - 0.012 * strength)
  elseif kind == "snow" then s.power = math.max(0, s.power - 0.006 * strength)
  elseif kind == "storm" and strength > 0.5 and fk.hash("bolt", key, second) % dangers.BOLT.odds == 0 then
    local h = fk.hash("bolt-at", key, second)
    local p = chain.suit()
    local a, d = (h % 628) / 100, (h // 628) % dangers.BOLT.near
    local x, z = p.x + fk.math.cos(a) * d, p.z + fk.math.sin(a) * d
    if d < dangers.BOLT.deadly then hurt(dangers.BOLT.harm * (1 - d / dangers.BOLT.deadly)) end
    sim.emit("bolt", { position = { x, chain.ground(x, z), z }, strength = 1 })
  end
end

-- The weather on the range's world now: kind, strength (the same the sky shows).
function dangers.weather()
  local universe, weather = require("universe"), require("weather")
  local g, v = universe.ground(), universe.view()
  if not g then return "clear", 0 end
  local site = v.place and v.sys.bodies[v.place]
  local kinds = weather.kinds(g.desc, v.air, site and (site.temperature or 288) < 268)
  return weather.at(v.seed, kinds, sim.tick * sim.dt)
end

-- Each tick: once a second, the weather, the swarms, the snappers and the behemoths.
function dangers.tick(hurt)
  local key = sensors.state().world
  local every = math.floor(1 / sim.dt)
  if not key or sim.tick % every ~= 0 then return end
  local second = sim.tick // every
  local on_foot = chain.on_foot()
  local p = chain.suit()
  if on_foot then
    local kind, strength = dangers.weather()
    weather_bite(kind, strength, hurt, key, second)
  end
  for _, h in ipairs(sensors.hazards()) do
    local function near(x, z, r) local dx, dz = x - h.x, z - h.z return dx * dx + dz * dz < r * r end
    if h.kind == "swarm" and on_foot and near(p.x, p.z, dangers.SWARM.reach) then
      hurt(dangers.SWARM.harm)
      suit().filter = math.max(0, suit().filter - dangers.SWARM.filter)
    elseif h.kind == "snapper" and on_foot and second % 2 == 0 and near(p.x, p.z, dangers.SNAPPER.reach) then
      hurt(dangers.SNAPPER.harm)
      sim.emit("snap", { position = { h.x, chain.ground(h.x, h.z) + 1, h.z }, strength = 0.6 })
    elseif h.kind == "behemoth" and second % dangers.BEHEMOTH.every == 0 then
      if on_foot and near(p.x, p.z, h.size * 0.6) then hurt(dangers.BEHEMOTH.harm) end
      for _, d in ipairs(chain.state().dolls) do
        if chain.here(d) and (d.kind == "walker" or d.kind == "land_explorer") and near(d.x, d.z, h.size * 0.8 + 20) then
          d.damage = math.min(1, (d.damage or 0) + dangers.BEHEMOTH.damage * (d.modules and d.modules.plating and 0.5 or 1))
          sim.emit("trample", { position = { d.x, d.y, d.z }, kind = d.kind, strength = 0.9 })
        end
      end
    end
  end
end

function dangers.install()
  for _, f in ipairs(sensors.world_hooks) do if f == dangers.populate then return end end
  sensors.world_hooks[#sensors.world_hooks + 1] = dangers.populate
end

-- Presentation ------------------------------------------------------------------------------------------------------

local function snapper_parts()
  local p = {}
  for i = 0, 4 do -- leaves fanned out low, and the jaws on a stalk
    local a = i / 5 * 2 * math.pi
    p[#p + 1] = { "taper", at = { math.cos(a) * 0.9, 0.12, math.sin(a) * 0.9 }, size = { 1.6, 0.15, 0.6 }, top = { 0.3, 0.5 }, color = require("look").lift({ 0.25, 0.42, 0.18 }) }
  end
  p[#p + 1] = { "strut", from = { 0, 0, 0 }, to = { 0, 1.1, 0 }, size = { 0.16, 0.16 }, color = require("look").lift({ 0.3, 0.45, 0.2 }) }
  p[#p + 1] = { "taper", at = { 0, 1.35, 0.15 }, size = { 0.9, 0.5, 0.7 }, top = { 0.6, 0.2 }, color = { 0.62, 0.18, 0.2 } }
  p[#p + 1] = { "taper", at = { 0, 1.05, 0.15 }, size = { 0.9, 0.4, 0.7 }, top = { 1, 1 }, shift = { 0, 0 }, color = { 0.55, 0.15, 0.18 } }
  return p
end

local function behemoth_parts()
  local hide, belly = { 0.38, 0.33, 0.28 }, { 0.5, 0.45, 0.38 }
  local p = { -- a long low body on six legs, a head held low, a ridge of plates (in units of its size)
    { "lathe", axis = "z", at = { 0, 0.55, 0 }, stations = { { -0.5, 0.05 }, { -0.35, 0.17 }, { 0.1, 0.2 }, { 0.35, 0.14 }, { 0.45, 0.08 } }, sides = 10, color = hide },
    { "lathe", axis = "z", at = { 0, 0.42, 0.56 }, stations = { { -0.08, 0.08 }, { 0.06, 0.07 }, { 0.12, 0.03 } }, sides = 8, color = belly },
  }
  for _, z in ipairs({ -0.25, 0.0, 0.25 }) do
    p[#p + 1] = { "strut", from = { 0.14, 0.5, z }, to = { 0.24, 0, z + 0.04 }, size = { 0.06, 0.06 }, color = hide, mirror = true }
  end
  for z = -0.4, 0.35, 0.1 do
    p[#p + 1] = { "taper", at = { 0, 0.77, z }, size = { 0.06, 0.08, 0.06 }, top = { 0.1, 0.4 }, color = belly }
  end
  return p
end

-- Draws the swarms, snappers and behemoths near eye.
function dangers.draw(state, eye, now)
  local hull, mat4 = require("dolls.hull"), require("mat4")
  state.snapper = state.snapper or fk.gfx.mesh(hull.build(snapper_parts(), 1))
  state.behemoth = state.behemoth or fk.gfx.mesh(hull.build(behemoth_parts(), 1))
  local n = 0
  for _, h in ipairs(sensors.hazards()) do
    local dx, dz = h.x - eye[1], h.z - eye[3]
    local d2 = dx * dx + dz * dz
    if h.kind == "snapper" and d2 < 250 * 250 then
      local s = h.size / 3
      local m = mat4.multiply(mat4.translation(h.x, chain.ground(h.x, h.z), h.z), { s, 0, 0, 0, 0, s * (1 + 0.05 * math.sin(now * 2 + h.phase)), 0, 0, 0, 0, s, 0, 0, 0, 0, 1 })
      fk.gfx.draw(state.snapper, m, { roughness = 0.7 })
      n = n + 1
    elseif h.kind == "behemoth" and d2 < 8000 * 8000 then
      local yaw = h.phase + now * 0.02 -- (it walks round its range: facing along it)
      local m = mat4.multiply(mat4.translation(h.x, chain.ground(h.x, h.z), h.z),
        mat4.multiply(mat4.rotation_y(yaw + math.pi / 2), { h.size, 0, 0, 0, 0, h.size, 0, 0, 0, 0, h.size, 0, 0, 0, 0, 1 }))
      fk.gfx.draw(state.behemoth, m, { roughness = 0.8 })
      n = n + 1
    elseif h.kind == "swarm" and d2 < 80 * 80 then -- a cloud of dark motes, swirling where it is
      fk.gfx.emit({ count = 10, position = { h.x, chain.ground(h.x, h.z) + 1.6, h.z }, radius = 3, direction = { 0, 0.2, 0 }, spread = 1,
        speed_min = 0.8, speed_max = 2.5, life_min = 1.5, life_max = 3, size = 0.14, size_end = 0.1, color = { 0.08, 0.07, 0.05 },
        alpha = 1, alpha_end = 0.2 })
      n = n + 1
    end
  end
  return n
end

return dangers

-- Where the test range is in the universe (navigation-maps spec). The simulation keeps the current star and the
-- world the range stands on (the "universe" component) and handles the jump command; gravity follows the world.
-- The presentation turns that into the sky: the real star lights the range, turning with the world's day; the sky's
-- colour follows the world's air; the other bodies of the system hang in the sky (scaled space); the stars of the
-- galaxy shine at night or always on worlds without air.
local sim = require("fk.sim")
local galaxy = require("fk.galaxy")
local systems = require("gen.systems")
local frames = require("fk.frames")
local units = require("gen.units")

local planets = require("gen.planets")
local planet_view = require("planet_view")
local star_view = require("star_view")
local bonus = require("bonus") -- (crews spec: the officers' bonuses)

local universe = {}

universe.RANGE = 20 -- light-years a jump reaches
universe.range_factor = nil -- function() -> how far the drive's upgrades stretch the range (research.lua)

-- How far a jump reaches now (light-years).
function universe.reach()
  return universe.RANGE * (universe.range_factor and universe.range_factor() or 1) * (universe.reach_bonus and universe.reach_bonus() or 1)
    * bonus.factor("jump_range") -- (crews: the astrogator, the jump-drive engineer)
end
local AU = units.AU
local TAU = 2 * fk.math.pi
local PREFERRED = { "terran", "ocean", "desert", "super_earth", "eyeball", "glacier", "barren", "ice", "iron", "lava",
  "carbon", "shattered", "mini_neptune", "ice_giant", "gas_giant", "hot_jupiter" }

-- The galaxy star with this seed in that sector.
function universe.star(sector, seed)
  for _, s in ipairs(galaxy.sector(sector[1], sector[2], sector[3])) do
    if s.seed == seed then return s end
  end
end

-- The world a range stands on: the first body of the most welcoming class.
function universe.place_for(sys)
  for _, class in ipairs(PREFERRED) do
    for i, b in ipairs(sys.bodies) do
      if b.class == class then return i end
    end
  end
  return nil -- no bodies at all: the range floats in space
end

-- Surface gravity (m/s^2) of a body, kept between 0.5 and 30 so walking still works.
function universe.gravity(body)
  if not body then return 0.5 end
  local g = units.G * body.mass * units.EARTH_MASS / (body.radius * body.radius)
  return math.max(0.5, math.min(30, g))
end

-- The planets of a system: their places among its bodies, in order.
function universe.planets(sys)
  local out = {}
  for i, b in ipairs(sys.bodies) do if b.kind == "planet" then out[#out + 1] = i end end
  return out
end

-- Where a new game starts: the nearest Sun-like star with a terran or ocean world (else the galaxy's home star).
-- A story's home (nine: story-start spec) has nine planets, one of them such a world: the first there is, from the galaxy's
-- home outwards.
universe.NINE = 9
function universe.home(nine)
  if nine then
    local seen = {}
    for _, reach in ipairs({ 30, 60, 120, 240 }) do
      for _, star in ipairs(galaxy.near(fk.galaxy.HOME, reach, function(s) return s.kind == "star" and s.mass >= 0.5 and s.mass <= 1.5 end)) do
        if not seen[star.seed] then
          seen[star.seed] = true
          local sys = systems.generate(star)
          local p = universe.place_for(sys)
          local class = p and sys.bodies[p].kind == "planet" and sys.bodies[p].class
          if (class == "terran" or class == "ocean") and #universe.planets(sys) == universe.NINE and universe.landable(sys, p) then return star, sys, p end
        end
      end
    end
  end
  local sunlike = function(s) return s.kind == "star" and s.mass >= 0.7 and s.mass <= 1.3 end
  for _, star in ipairs(galaxy.near(fk.galaxy.HOME, 60, sunlike)) do
    local sys = systems.generate(star)
    local p = universe.place_for(sys)
    if p and (sys.bodies[p].class == "terran" or sys.bodies[p].class == "ocean") then return star, sys, p end
  end
  local star = galaxy.home_star()
  local sys = systems.generate(star)
  return star, sys, universe.place_for(sys)
end

-- Tiers (distance-difficulty spec): the farther a star from Harbour's, the harsher its worlds and the better its pay.
-- The bands are light-years; the drive reaches 20 at first, so tiers 4 and 5 wait on its research.
universe.TIERS = { 8, 16, 28, 42 }
local home = {} -- (Harbour's star never moves: found once a game)

-- Star s's tier, 1 to 5, from its distance to Harbour's star.
function universe.tier(s)
  local u = universe.id and sim.alive(universe.id) and universe.state() or {} -- (a story's home is in its state)
  if not home.position or home.seed ~= u.home or home.galaxy ~= fk.seed() then
    local star = u.home and universe.star(u.home_sector, u.home) or universe.home()
    home = { seed = u.home, galaxy = fk.seed(), position = star.position }
  end
  local d, tier = galaxy.distance(home.position, s.position), 1
  for _, band in ipairs(universe.TIERS) do if d >= band then tier = tier + 1 end end
  return tier
end

-- The tier of the star the range is at; 3 (the middle) where there is no universe yet (a bare test).
function universe.tier_here()
  local ok, v = pcall(universe.view)
  return ok and v and v.star and universe.tier(v.star) or 3
end

-- Simulation ------------------------------------------------------------------------------------------------------

-- Sets up the universe component at the home star and the jump command. on_gravity(g) is told the surface gravity.
function universe.install(on_gravity, story)
  local home, sys, place = universe.home(story)
  universe.id = sim.create()
  sim.set(universe.id, "universe", { seed = home.seed, sector = { home.sector[1], home.sector[2], home.sector[3] },
    place = place or 0, jumps = 0, home = story and home.seed or nil, home_sector = story and { home.sector[1], home.sector[2], home.sector[3] } or nil })
  universe.on_gravity = on_gravity
  on_gravity(universe.gravity(sys.bodies[place]))
  sim.on("jump", function(args)
    if universe.can_jump and not universe.can_jump() then return end -- only from the Jump Ship's bridge (main.lua)
    local u = sim.get(universe.id, "universe")
    local from, to = universe.star(u.sector, u.seed), universe.star(args.sector, args.seed)
    if not to or galaxy.distance(from.position, to.position) > universe.reach() or to.seed == u.seed then return end
    local target = systems.generate(to)
    local p, site = universe.left(to.seed, nil) -- (back where dolls were left: over their world)
    p = p or universe.place_for(target)
    u.seed, u.sector, u.place, u.jumps = to.seed, { args.sector[1], args.sector[2], args.sector[3] }, p or 0, u.jumps + 1
    universe.on_gravity(universe.gravity(target.bodies[p]))
    u.site = site
    require("crews").deed("tier", universe.tier(to)) -- (a new tier reached: a deed for the officers' threads)
    sim.emit("jump", { seed = to.seed })
  end)
  sim.on("survey", function(args) -- another world of this system (landing-sites spec); then its sites are offered
    if universe.survey(tonumber(args.place), 1) and universe.on_survey and universe.ground() and universe.can_survey(universe.state().place) then universe.on_survey() end
  end)
end

function universe.state() return sim.get(universe.id, "universe") end

-- The key of the world and site the range is at: "<star>/<body>", and "/<site>" for sites after the first (so the
-- first site of every world keeps the key, and its hazards, ruins and digs, it always had).
function universe.key()
  local u = universe.state()
  return u.seed .. "/" .. u.place .. ((u.site or 1) > 1 and ("/" .. u.site) or "")
end

-- Where dolls were left in the system of star seed: the world (place, or the first found) and the site of those down on
-- its ground, or nil. The Jump Ship leaves the others where they are; back there, the range is built where they stand.
function universe.left(seed, place)
  local chain, dolls = require("chain"), require("dolls")
  if not (chain.id and sim.alive(chain.id)) then return nil end
  local world, site
  for _, d in ipairs(chain.state().dolls) do
    if d.system == seed and d.world and (not place or d.world == place) then
      world = world or d.world
      if d.world == world and dolls.by_id[d.kind].place ~= "orbit" then site = site or d.site end
    end
  end
  return world, site
end

-- Whether the Commander may go to world place now (nil: to any; the survey command), or choose a site on the world here
-- (place: this one). To another world the Jump Ship goes, and what it deployed stays; the site is chosen from the controls
-- of a doll in orbit, with nothing of the chain down on the ground or in the sky here (its ground is built round the site).
function universe.can_survey(place)
  local chain = require("chain")
  if not (chain.id and sim.alive(chain.id)) then return true end
  local dolls = require("dolls")
  local c = chain.current()
  if chain.walking() or dolls.by_id[c.kind].place ~= "orbit" then return false end
  if place ~= universe.state().place then return c.kind == "jump_ship" end
  for _, d in ipairs(chain.state().dolls) do
    if chain.here(d) and dolls.by_id[d.kind].place ~= "orbit" then return false end
  end
  return true
end

-- Presentation ----------------------------------------------------------------------------------------------------

local view = {} -- the current system, its sky map and the range's orientation, rebuilt when the star changes

local function star_position(sys, i, t)
  local s = sys.stars[i]
  return s.orbit and fk.orbit.state(s.orbit, t) or { 0, 0, 0 }
end

-- A body's position in the system (metres from the root) at time t.
local function position(sys, i, t)
  local b = sys.bodies[i]
  local base = { 0, 0, 0 }
  if b.around == "star" then base = star_position(sys, b.parent, t)
  elseif b.around == "body" then base = position(sys, b.parent, t) end
  if not b.orbit then return base end
  local p = fk.orbit.state(b.orbit, t)
  return { base[1] + p[1], base[2] + p[2], base[3] + p[3] }
end
universe.position = position

local function normalize(v)
  local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
  return l > 0 and { v[1] / l, v[2] / l, v[3] / l } or { 0, 1, 0 }
end

-- The rotation taking unit vector a to unit vector b (shortest arc).
local function arc(a, b)
  local c = a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
  if c < -0.999999 then return { 1, 0, 0, 0 } end
  local x, y, z = a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]
  local w = 1 + c
  local l = math.sqrt(x * x + y * y + z * z + w * w)
  return { x / l, y / l, z / l, w / l }
end

local function axis_angle(axis, angle)
  local s = fk.math.sin(angle / 2)
  return { axis[1] * s, axis[2] * s, axis[3] * s, fk.math.cos(angle / 2) }
end

universe.SUN_AT_START = normalize({ 0.55, 0.45, -0.7 }) -- where the star stands over the range when it arrives

-- The vector from the range's world (body place) to star i at time t (system axes).
local function offset_from(sys, place, i, t)
  local s, p = star_position(sys, i, t), position(sys, place, t)
  return { s[1] - p[1], s[2] - p[2], s[3] - p[3] }
end

local choose_ground -- below

local function rebuild(u)
  local star = universe.star(u.sector, u.seed)
  local sys = systems.generate(star)
  view = { seed = u.seed, star = star, sys = sys, place = sys.bodies[u.place] and u.place or nil, site = u.site or 1 }
  view.map = fk.gfx.starfield(fk.seed(), star.position, 100, 256) -- baked in the background
  local b = view.place and sys.bodies[view.place]
  view.air = b and b.atmosphere and b.atmosphere.pressure > 0.005 and b.atmosphere or nil
  view.optics = view.air and planets.describe(b).atmosphere or nil -- scattering coefficients for the sky
  if b then
    local tilt = b.tilt or 0
    view.axis = { fk.math.sin(tilt), fk.math.cos(tilt), 0 }
    if b.day and b.day > 0 then view.rate = TAU / b.day
    elseif b.orbit then view.rate = TAU / fk.orbit.period(b.orbit) -- locked: one turn per orbit
    else view.rate = 0 end
    local to_star = sys.stars[1] and normalize(offset_from(sys, view.place, 1, 0)) or nil
    view.start = to_star and arc(universe.SUN_AT_START, to_star) or { 0, 0, 0, 1 }
    view.ground = choose_ground(view, b, to_star) or false
  else
    view.axis, view.rate, view.start = { 0, 1, 0 }, 0, { 0, 0, 0, 1 }
  end
end

universe.SITE = 140 -- metres: the levelled site around the range's pad
universe.SITES = 3  -- landing sites offered on a world (landing-sites spec; the menu has four keys): by the water, plains, highlands
universe.WATERS_N, universe.WATERS_CELL = 256, 16 -- the square of rivers and lakes around the range (4 km)
universe.CLOUD_STEPS = 24 -- samples through the cloud layer (graphics levels; 0: no clouds)

-- The ground of the range's world (terrain-streaming spec): its surface (fk.planet) with the range's site levelled,
-- and the fixed rotation from the world's own axes into the range's local axes. The range turns with its world, so
-- in local axes the ground never moves. Two turns are free: the world's about its own axis at the start, and the
-- range's about the direction of the star (which keeps the star where it stands on arrival). Each pair is a candidate
-- site; a world without land keeps the first.
universe.PAD_GRADE = 25 -- metres the ground may rise or fall 150 m from a site before it is too steep for the pad

-- What lies around a candidate site (up: the direction from the world's centre; east, north: along the ground):
-- whether the sea is in sight (within 3 km), how much the ground rises and falls within 4 km, and whether the pad's
-- ground is gentle enough.
local function survey_site(surface, radius, up, east, north, h)
  local function at(x, z)
    local d = { up[1] * radius + east[1] * x + north[1] * z, up[2] * radius + east[2] * x + north[2] * z, up[3] * radius + east[3] * x + north[3] * z }
    local l = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
    return surface:height(d[1] / l, d[2] / l, d[3] / l)
  end
  for _, o in ipairs({ { 150, 0 }, { -150, 0 }, { 0, 150 }, { 0, -150 } }) do
    if math.abs(at(o[1], o[2]) - h) > universe.PAD_GRADE then return nil end
  end
  local water, lo, hi = false, h, h
  for i = 0, 7 do
    local a = i * TAU / 8
    local c, s = fk.math.cos(a), fk.math.sin(a)
    for _, r in ipairs({ 1500, 3000 }) do water = water or at(c * r, s * r) < 0 end
    local far = at(c * 4000, s * 4000)
    lo, hi = math.min(lo, far), math.max(hi, far)
  end
  return { water = water, rise = hi - lo }
end

-- Low land with the sea within 200 km (east, north: along the ground at up): a site moved a kilometre or two inland
-- of the shore and turned so the sea lies to its north, as {to_body, up, height}, or nil. (The candidates lie hundreds of kilometres apart: few would see the sea.)
local function to_coast(surface, radius, c, east, north)
  local function dir(x, z)
    local d = { c.up[1] * radius + east[1] * x + north[1] * z, c.up[2] * radius + east[2] * x + north[2] * z, c.up[3] * radius + east[3] * x + north[3] * z }
    local l = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
    return { d[1] / l, d[2] / l, d[3] / l }
  end
  local function h(x, z) local d = dir(x, z) return surface:height(d[1], d[2], d[3]) end
  for i = 0, 7 do
    local a = i * TAU / 8
    local cx, cz = fk.math.cos(a), fk.math.sin(a)
    local near = 0
    for _, r in ipairs({ 6000, 12000, 25000, 50000, 100000, 200000 }) do
      if h(cx * r, cz * r) < 0 then -- the sea: find the shore between near and r, then step back inland
        local lo, hi = near, r
        for _ = 1, 16 do
          local mid = (lo + hi) / 2
          if h(cx * mid, cz * mid) < 0 then hi = mid else lo = mid end
        end
        for _, inland in ipairs({ 800, 1500, 2500 }) do -- (coastal plains rise slowly: a few metres up is enough for the pad)
          local back = math.max(0, lo - inland)
          local up = dir(cx * back, cz * back)
          local height = surface:height(up[1], up[2], up[3])
          if height > 4 then -- (turned so the sea lies north: the chain stands south of the range, inland)
            local turn = axis_angle({ 0, 1, 0 }, TAU / 4 - a) -- (atan2(cos a, sin a), without the platform's atan)
            return { to_body = frames.multiply(frames.multiply(arc(c.up, up), c.to_body), turn), up = up, height = height }
          end
        end
        break
      end
      near = r
    end
  end
  return nil
end

function choose_ground(v, b, to_star)
  local desc = planets.describe(b)
  if not desc.surface or desc.bands then return nil end
  local tilt = arc({ 0, 1, 0 }, v.axis)
  local first, land
  local found = {} -- (landing-sites spec: candidate sites on gentle land, each with what lies around it)
  for p = 0, to_star and 15 or 0 do
    local start = to_star and frames.multiply(axis_angle(to_star, p * TAU / 16), v.start) or v.start
    for k = 0, 63, 2 do
      local b0 = frames.multiply(tilt, axis_angle({ 0, 1, 0 }, k * TAU / 64))
      local to_body = frames.multiply(frames.conjugate(b0), start) -- local axes into the world's
      local up = frames.rotate(to_body, { 0, 1, 0 })
      first = first or { start = start, to_body = to_body, up = up }
      local h = desc.surface:height(up[1], up[2], up[3])
      if h > 20 then
        land = land or { start = start, to_body = to_body, up = up, height = h, label = "highlands" } -- (all too steep: still land)
        local east, north = frames.rotate(to_body, { 1, 0, 0 }), frames.rotate(to_body, { 0, 0, 1 })
        local around = survey_site(desc.surface, b.radius, up, east, north, h)
        if around then found[#found + 1] = { start = start, to_body = to_body, up = up, height = h, water = around.water, rise = around.rise } end
        local coast = desc.ocean and h < 600 and not (around and around.water) and to_coast(desc.surface, b.radius, { up = up, to_body = to_body }, east, north)
        if coast then
          local ce, cn = frames.rotate(coast.to_body, { 1, 0, 0 }), frames.rotate(coast.to_body, { 0, 0, 1 })
          local near = survey_site(desc.surface, b.radius, coast.up, ce, cn, coast.height)
          if near and near.water then
            found[#found + 1] = { start = start, to_body = coast.to_body, up = coast.up, height = coast.height, water = true, rise = near.rise }
          end
        end
      end
    end
  end
  -- A mix (the owner's choice): by the water where the world has any, on open plains, in the highlands; far apart.
  local sites = {}
  local function apart(c)
    for _, s in ipairs(sites) do
      if s.up[1] * c.up[1] + s.up[2] * c.up[2] + s.up[3] * c.up[3] > 0.85 then return false end -- (within about 30 degrees)
    end
    return true
  end
  local kinds = { { "coast", function(c) return c.water and c.rise end }, { "plains", function(c) return not c.water and -c.rise end },
    { "highlands", function(c) return c.rise end } }
  for _, kind in ipairs(kinds) do
    local best, score
    for _, c in ipairs(found) do
      local sc = kind[2](c)
      if sc and apart(c) and (not score or sc > score) then best, score = c, sc end
    end
    if best then
      best.label = kind[1]
      sites[#sites + 1] = best
    end
  end
  if #sites == 0 and land then sites[1] = land end
  v.sites = sites
  local site = sites[v.site or 1] or sites[1] or first
  local up, to_body = site.up, site.to_body
  v.start = site.start
  desc.surface:flatten(up[1], up[2], up[3], universe.SITE)
  if desc.phased then planet_view.zone(desc, up) end -- (the plan: the ground's detail ready around the site from the start)
  local east, north = frames.rotate(to_body, { 1, 0, 0 }), frames.rotate(to_body, { 0, 0, 1 })
  local waters = desc.ocean and desc.surface:waters({ up = up, east = east, north = north, n = universe.WATERS_N,
    cell = universe.WATERS_CELL, keep = 2 * universe.SITE }) or nil -- rivers and lakes around the range
  return { desc = desc, surface = desc.surface, radius = b.radius, up = up, east = east, north = north, waters = waters,
    to_local = frames.conjugate(to_body),
    centre = { 0, -(b.radius + desc.surface:height(up[1], up[2], up[3])) - 0.05, 0 } } -- drawn just under the deck
end

-- Whether body i of the system has ground to set the chain down on (not a gas or ice giant).
function universe.landable(sys, i)
  local b = sys.bodies[i]
  if not b then return false end
  local d = planets.describe(b)
  return d.surface ~= nil and not d.bands
end

-- Whether star s has a world to come down on (the one its range would stand on: universe.place_for).
function universe.welcoming(s)
  local sys = systems.generate(s)
  local place = universe.place_for(sys)
  return place ~= nil and universe.landable(sys, place)
end

-- Takes the range to world place of this system, at site (1..SITES); false (and a refusal event) when it may not go.
function universe.survey(place, site)
  local u = sim.get(universe.id, "universe")
  local sys = systems.generate(universe.star(u.sector, u.seed))
  place, site = place or u.place, math.floor(site or 1)
  local body = sys.bodies[place]
  if place ~= u.place then site = select(2, universe.left(u.seed, place)) or site end
  if not body or not (body.kind == "planet" or universe.landable(sys, place)) or site < 1 or site > universe.SITES or not universe.can_survey(place) then
    sim.emit("survey_refused", {})
    return false
  end
  if place == u.place and site == (u.site or 1) then return true end
  local moved = place ~= u.place
  u.place, u.site = place, site > 1 and site or nil
  universe.on_gravity(universe.gravity(sys.bodies[place]))
  sim.emit("survey", { place = place, site = site, moved = moved })
  return true
end

-- The landing sites of the range's world (landing-sites spec): {{label, height}}, the first the one there always was.
-- Labels say what the land is like there.
function universe.sites()
  local v = universe.view()
  local out = {}
  for i, s in ipairs(v.sites or {}) do
    out[i] = { label = s.label, height = s.height }
  end
  return out
end

-- The current view of the universe, rebuilt after a jump or a load.
function universe.view()
  local u = universe.state()
  if view.seed ~= u.seed or (view.place or 0) ~= u.place or view.site ~= (u.site or 1) then rebuild(u) end
  return view
end

-- The range's ground (see ground above), or nil where there is none to stand on (gas giants, no world).
function universe.ground() return universe.view().ground or nil end

-- What to draw below the range (terrain.draw): its ground, or the globe of a world with none to stand on (a giant).
function universe.globe()
  local v = universe.view()
  local b = v.place and v.sys.bodies[v.place]
  if v.ground or not b then return v.ground or nil end
  v.globe = v.globe or { desc = planets.describe(b), centre = { 0, -b.radius, 0 }, radius = b.radius, to_local = frames.IDENTITY }
  return v.globe
end

-- The range's orientation at time t: local axes (y up) into system axes.
local function orientation(v, t)
  return frames.multiply(axis_angle(v.axis, v.rate * t), v.start)
end

local SKY = { n2o2 = { 0.13, 0.17, 0.3 }, n2co2 = { 0.16, 0.2, 0.28 }, n2 = { 0.14, 0.16, 0.24 }, co2 = { 0.3, 0.2, 0.13 },
  sulfur = { 0.32, 0.27, 0.1 }, n2ch4 = { 0.3, 0.2, 0.08 }, co = { 0.22, 0.16, 0.12 }, h2he = { 0.2, 0.22, 0.3 } }

local PALETTE = { lava = { 0.9, 0.35, 0.1 }, iron = { 0.45, 0.4, 0.38 }, barren = { 0.5, 0.48, 0.45 }, desert = { 0.8, 0.62, 0.4 },
  terran = { 0.3, 0.5, 0.55 }, ocean = { 0.15, 0.35, 0.65 }, ice = { 0.85, 0.9, 0.95 }, glacier = { 0.75, 0.85, 0.95 },
  carbon = { 0.15, 0.14, 0.13 }, super_earth = { 0.45, 0.5, 0.4 }, mini_neptune = { 0.55, 0.75, 0.85 },
  ice_giant = { 0.45, 0.65, 0.9 }, gas_giant = { 0.85, 0.72, 0.55 }, hot_jupiter = { 0.6, 0.35, 0.25 },
  eyeball = { 0.6, 0.55, 0.5 }, shattered = { 0.4, 0.35, 0.33 }, comet = { 0.8, 0.85, 0.9 } }
universe.PALETTE = PALETTE

-- The light over the range at time t (seconds): sun direction (local), colour, intensity, sky colour, ambient,
-- star-map strength and the rotation from local into galaxy axes.
function universe.light(t)
  local v = universe.view()
  local q = orientation(v, t)
  local inv = frames.conjugate(q)
  local out = { rotation = q, air = v.air }
  local sys = v.sys
  local day = 0
  if v.place and sys.stars[1] then
    local off = offset_from(sys, v.place, 1, t)
    local d = normalize(frames.rotate(inv, off))
    local au = math.sqrt(off[1] * off[1] + off[2] * off[2] + off[3] * off[3]) / AU
    local flux = sys.stars[1].luminosity / (au * au)
    day = math.max(0, math.min(1, (d[2] + 0.1) / 0.35))
    local warm = v.air and math.max(0, math.min(1, d[2] * 1.6)) or 1 -- low suns redden in air
    local c = sys.stars[1].color
    out.sun = { direction = d, color = { c[1], c[2] * (0.55 + 0.45 * warm), c[3] * (0.3 + 0.7 * warm) },
      intensity = 5 * fk.math.pow(math.max(flux, 1e-6), 0.4) * math.max(0, math.min(1, (d[2] + 0.05) / 0.15)) }
  else
    out.sun = { direction = { 0, -1, 0 }, color = { 0, 0, 0 }, intensity = 0 }
  end
  if v.place and sys.stars[2] then -- a binary's second star: its own coloured light, no shadows
    local off = offset_from(sys, v.place, 2, t)
    local d = normalize(frames.rotate(inv, off))
    local au = math.sqrt(off[1] * off[1] + off[2] * off[2] + off[3] * off[3]) / AU
    local flux = sys.stars[2].luminosity / (au * au)
    out.sun2 = { direction = d, color = sys.stars[2].color,
      intensity = 5 * fk.math.pow(math.max(flux, 1e-6), 0.4) * math.max(0, math.min(1, (d[2] + 0.05) / 0.15)) }
  end
  local sky = v.air and (SKY[v.air.gas] or SKY.n2) or { 0, 0, 0 }
  local thin = v.air and math.max(0, math.min(1, (fk.math.log(v.air.pressure) / fk.math.log(10) + 2) / 2)) or 0
  local k = day * thin
  out.background = { 0, 0, 0 } -- space: the air's own scattering makes the sky (fk.gfx.atmosphere)
  if v.optics then
    local o, R = v.optics, sys.bodies[v.place].radius
    local ground = PALETTE[sys.bodies[v.place].class] or PALETTE.barren
    local g = universe.ground()
    out.atmosphere = { centre = g and g.centre or { 0, -R, 0 }, radius = R, top = o.top, height = o.height, rayleigh = o.rayleigh, mie = o.mie,
      absorb = o.absorb, ground = ground }
    local cover = g and g.desc.cloud_cover
    if cover and universe.CLOUD_STEPS > 0 then -- the world's clouds, drifting with the wind (presentation time)
      local bottom = o.height * 0.22
      out.atmosphere.clouds = { bottom = bottom, top = bottom + o.height * 0.3, cover = math.min(0.75, cover + 0.1),
        density = 0.006, offset = { t * 9, 0, t * 4 }, steps = universe.CLOUD_STEPS }
    end
  end
  -- (visual-style: a bright, soft fill, so the side away from the star reads pale rather than navy)
  out.ambient = { sky = { 0.03 + 0.5 * k, 0.03 + 0.56 * k, 0.04 + 0.68 * k }, ground = { 0.03 + 0.34 * day, 0.03 + 0.3 * day, 0.03 + 0.25 * day } }
  out.stars = 1 - k
  out.galaxy_rotation = q -- system axes are galaxy axes
  return out
end



-- Draws the system's other bodies and stars in the sky over the range at time t, in local axes.
-- Draws the system's other bodies and stars in the sky over the range at time t, in local axes: real planets (with
-- their surfaces and air) when they look larger than a few pixels, small spheres when they are points of light.
-- focal: pixels per radian of the view.
function universe.draw_sky(t, sphere, light, focal)
  local v = universe.view()
  local sys = v.sys
  local inv = frames.conjugate(light.rotation)
  local here = v.place and position(sys, v.place, t) or { 0, 0, 0 }
  focal = focal or 300
  v.planets, v.stars = v.planets or {}, v.stars or {}
  local function relative(p)
    local rel = frames.rotate(inv, { p[1] - here[1], p[2] - here[2], p[3] - here[3] })
    return rel, math.sqrt(rel[1] * rel[1] + rel[2] * rel[2] + rel[3] * rel[3])
  end
  for i, s in ipairs(sys.stars) do
    local rel, d = relative(star_position(sys, i, t))
    if rel[2] >= -0.02 * d then
      v.stars[i] = v.stars[i] or star_view.new({ radius = math.max(s.radius, 1e4), color = s.color, pulsar = i == 1 and sys.pulsar },
        sys.seed + i)
      star_view.draw(v.stars[i], rel, t)
    end
  end
  for i, b in ipairs(sys.bodies) do
    if i ~= v.place and b.kind ~= "comet" then
      local rel, d = relative(position(sys, i, t))
      if d > b.radius * 1.01 and rel[2] >= -0.02 * d then -- above the horizon
        if b.radius / d * focal > 4 then
          if not v.planets[i] then v.planets[i] = planet_view.new(planets.describe(b), b.seed) end
          -- the body's axes: tilted, and turned by its day (presentation only)
          local spin = b.day and b.day > 0 and t * 2 * fk.math.pi / b.day or 0
          local q = frames.multiply(inv, frames.multiply({ fk.math.sin((b.tilt or 0) / 2), 0, 0, fk.math.cos((b.tilt or 0) / 2) },
            { 0, fk.math.sin(spin / 2), 0, fk.math.cos(spin / 2) }))
          v.planets[i]:draw(rel, q, focal, false, { sun = light.sun.direction, air = false })
        else
          local c = PALETTE[b.class] or PALETTE.barren
          local slice, at, k = frames.place_in_slices(rel, b.radius)
          fk.gfx.draw(sphere, frames.matrix(frames.IDENTITY, at, b.radius * k), { slice = slice, roughness = 0.9, color = c })
        end
      end
    end
  end
end

return universe

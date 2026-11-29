-- Rival spacefarers (factions spec): the system's spacefarers (factions.lua) as actors. Now and then their ship flies in
-- over the world (a sensor contact, "RIVAL SHIP"), comes to the Commander, hails, and acts on its attitude: hostile
-- crews take a doll left alone (or board the doll the Commander is in), friendly ones share what they know (the ruin
-- on the sensors), the rest pass by; then it climbs away. Simulation: the ship is a hazard of the world, moved here;
-- when it comes is from the world's named stream.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")
local factions = require("factions")

local rivals = {}

sensors.HAZARDS.rival = { signature = "EM", size = { 60, 60 }, stealth = 0, name = "RIVAL SHIP" }

rivals.FIRST = { 300, 600 }   -- seconds before the first visit to a world
rivals.EVERY = { 900, 1500 }  -- seconds between visits
rivals.SPEED = 150            -- m/s
rivals.HEIGHT = 150           -- metres above the ground (in sight while it hails)
rivals.FROM = 6000            -- metres away it comes in from
rivals.HAIL = 300             -- metres from the Commander where it stops and hails
rivals.STAY = 12              -- seconds it stays after hailing

-- (kept on the thieves' entity, and made when missing: saves from before the rivals load, and the entities keep their
-- numbers)
function rivals.state()
  local id = require("thieves").id
  local s = sim.get(id, "rivals")
  if not s then
    s = { world = nil, visits = 0, at = 0 }
    sim.set(id, "rivals", s)
  end
  return s
end

local function next_visit(key, n, range)
  local rng = fk.rng("rival-visit", key, n)
  return sim.tick + math.floor((range[1] + rng:float() * (range[2] - range[1])) / sim.dt)
end

-- The rival ship over the current world, or nil.
function rivals.ship()
  for _, h in ipairs(sensors.hazards()) do
    if h.kind == "rival" then return h end
  end
end

local function remove(ship)
  local list = sensors.hazards()
  for i, h in ipairs(list) do
    if h == ship then table.remove(list, i) return end
  end
end

-- What the crew does once it has hailed, by its attitude.
local function act(key, ship, attitude)
  if attitude == "hostile" then
    local c = chain.current()
    if c.kind ~= "exosuit" and require("interior").layout(c.kind).length > 60 and not chain.on_foot() then
      require("thieves").board(c) -- (boarders from the rival ship)
    else
      for _, d in ipairs(chain.state().dolls) do -- a doll on the ground nobody is in
        if d ~= c and d.kind ~= "exosuit" and require("thieves").steal(d) then break end
      end
    end
  elseif attitude == "trading" or attitude == "curious" then -- a gift: what they know of this world
    local site = require("artifacts").of(key)
    sensors.state().contacts["told-ruin"] = { id = -1, tick = sim.tick, x = site.x, z = site.z, size = 30, kind = "ruin", by = "rivals" }
    sim.emit("rival_gift", { position = { ship.x, ship.y, ship.z }, strength = 0.5 })
  end
end

-- Each tick: a visit when its time comes; the ship flies in, hails and acts, waits, and leaves.
function rivals.tick(key)
  local s = rivals.state()
  if not key then return end
  if s.world ~= key then s.world, s.at = key, next_visit(key, s.visits, rivals.FIRST) end
  local ship, dt = rivals.ship(), sim.dt
  if not ship then
    if sim.tick < s.at then return end
    local c = chain.on_foot() and chain.suit() or chain.current() -- (where the Commander is; not in orbit)
    if not chain.on_foot() and require("dolls").by_id[c.kind].place == "orbit" then return end
    local rng = fk.rng("rival-from", key, s.visits)
    local a = rng:float() * 2 * math.pi
    local x, z = c.x + rivals.FROM * fk.math.cos(a), c.z + rivals.FROM * fk.math.sin(a)
    ship = sensors.place("rival", x, z, 60)
    ship.y, ship.mode = chain.ground(x, z) + rivals.HEIGHT, "approach"
    s.visits = s.visits + 1
    sim.emit("rival", { position = { x, ship.y, z }, strength = 0.6 })
    return
  end
  local target = chain.on_foot() and chain.suit() or chain.current()
  local dx, dz = target.x - ship.x, target.z - ship.z
  local d = math.sqrt(dx * dx + dz * dz)
  local ground = chain.ground(ship.x, ship.z) + rivals.HEIGHT
  if ship.mode == "approach" then
    local step = math.min(rivals.SPEED * dt, math.max(0, d - rivals.HAIL))
    if d > 1e-6 then ship.x, ship.z, ship.yaw = ship.x + dx / d * step, ship.z + dz / d * step, fk.math.atan2(dx, dz) end
    ship.y = ship.y + (ground - ship.y) * 0.05
    if d <= rivals.HAIL + 1 then
      local attitude = factions.attitude(factions.of(key).spacefarers)
      sim.emit("hail", { position = { ship.x, ship.y, ship.z }, attitude = attitude, strength = 0.6 })
      act(key, ship, attitude)
      ship.mode, ship.until_tick = "stay", sim.tick + math.floor(rivals.STAY / sim.dt)
    end
  elseif ship.mode == "stay" then
    if sim.tick >= ship.until_tick then ship.mode = "leave" end
  else -- climbing away, then gone; the next visit later
    ship.y = ship.y + rivals.SPEED * dt
    if d > 1e-6 then ship.x, ship.z = ship.x - dx / d * rivals.SPEED * dt, ship.z - dz / d * rivals.SPEED * dt end
    if ship.y - ground > 8000 then
      remove(ship)
      s.at = next_visit(key, s.visits, rivals.EVERY)
    end
  end
end

-- Draws the rival ship (presentation): a gunmetal wedge with red panels, twin engines, a lit cockpit and nav lights
-- (visual-style: hostiles are gunmetal with red accents).
local look = require("look")
local DARK, PANEL, GLOW, RED = look.HOSTILE, { 0.72, 0.3, 0.26 }, { 1, 0.4, 0.2 }, look.DANGER
function rivals.draw(state, eye)
  local ship = rivals.ship()
  local hull, mat4 = require("dolls.hull"), require("mat4")
  for _, h in ipairs(sensors.hazards()) do -- a wreck (story/wreck.lua): a rival ship broken on the ground
    local dx, dz = h.x - eye[1], h.z - eye[3]
    if h.kind == "wreck" and dx * dx + dz * dz < 3000 * 3000 then
      state.wreck = state.wreck or fk.gfx.mesh(hull.build({
        { "taper", at = { 0, 0, 0 }, size = { 0.5, 0.12, 0.9 }, top = { 0.08, 0.6 }, shift = { 0, 0.2 }, color = look.TRIM },
        { "taper", at = { 0.3, -0.02, -0.25 }, size = { 0.3, 0.03, 0.3 }, top = { 0.1, 0.15 }, shift = { 0.12, -0.05 }, color = { 0.54, 0.24, 0.21 } },
        { "lathe", at = { 0.16, 0, -0.42 }, stations = { { 0.2, 0.06 }, { -0.05, 0.08 } }, sides = 10, color = look.TRIM } }, 60)) -- (burnt: trim grey, not black)
      local m = mat4.multiply(mat4.translation(h.x, chain.ground(h.x, h.z) + 2, h.z), mat4.multiply(mat4.rotation_y(h.yaw or 0), mat4.rotation_z(0.5)))
      for _, slice in ipairs({ "local", "planetary" }) do fk.gfx.draw(state.wreck, m, { roughness = 0.8, slice = slice }) end
    end
  end
  if not ship then return 0 end
  if not state.mesh then
    local parts = {
      { "taper", at = { 0, 0, 0 }, size = { 0.5, 0.12, 0.9 }, top = { 0.08, 0.6 }, shift = { 0, 0.2 }, color = DARK },
      { "taper", at = { 0, 0.07, 0.1 }, size = { 0.12, 0.06, 0.3 }, top = { 0.05, 0.15 }, color = PANEL },
      { "taper", at = { 0.3, -0.02, -0.25 }, size = { 0.3, 0.03, 0.3 }, top = { 0.1, 0.15 }, shift = { 0.12, -0.05 }, color = PANEL, mirror = true },
      { "lathe", at = { 0.16, 0, -0.42 }, stations = { { 0.2, 0.06 }, { -0.05, 0.08 } }, sides = 10, color = DARK, mirror = true },
    }
    local glow = {
      { "lathe", at = { 0.16, 0, -0.471 }, stations = { { 0, 0.07 }, { 0.002, 0.06 } }, sides = 10, color = GLOW, glow = true, mirror = true },
      { "box", at = { 0, 0.1, 0.2 }, size = { 0.05, 0.02, 0.1 }, color = { 1, 0.85, 0.6 }, glow = true },
      { "ball", at = { 0.45, -0.02, -0.3 }, r = 0.015, color = RED, glow = true, mirror = true },
    }
    state.mesh, state.glow = fk.gfx.mesh(hull.build(parts, 60)), fk.gfx.mesh(hull.build(glow, 60, "glow"))
  end
  local m = mat4.multiply(mat4.translation(ship.x, ship.y, ship.z), mat4.rotation_y(ship.yaw or 0))
  for _, slice in ipairs({ "local", "planetary" }) do -- (near or kilometres off: it spans both)
    fk.gfx.draw(state.mesh, m, { roughness = 0.5, metalness = 0.6, slice = slice })
    fk.gfx.draw(state.glow, m, { emission = { 4, 4, 4 }, emissive_colors = true, slice = slice })
  end
  return 1
end

return rivals

-- The tram along the hangars, seen (interior-transit spec) and the way to it (a waypoint on the visor). A car waits at
-- every stop, so the Commander never misses it (an open car with a canopy); riding, a car carries them; rails run between the stops. All
-- presentation: the ride itself is chain.lua's (the walk's ride).
local hull = require("dolls.hull")
local mat4 = require("mat4")
local interior = require("interior")

local tram = {}

tram.BACK = 6 -- metres from a stop to its waiting car, along the line (the car stands beyond the stop, towards the next)

local CAR = { -- an open car 7 m long along z, its floor at 0: a deck on a chassis, railings, a canopy on four posts
  { "box", at = { 0, 0.35, 0 }, size = { 2.8, 0.3, 7 }, color = { 0.86, 0.88, 0.9 } },
  { "box", at = { 0, 0.12, 0 }, size = { 2.2, 0.24, 7.2 }, color = { 0.3, 0.32, 0.36 } },
  { "box", at = { 1.35, 1.05, 0 }, size = { 0.08, 0.08, 6.8 }, color = { 0.6, 0.63, 0.68 }, mirror = true },
  { "box", at = { 1.35, 3.2, 0 }, size = { 0.12, 0.12, 6.8 }, color = { 0.6, 0.63, 0.68 }, mirror = true },
  { "box", at = { 1.35, 1.85, 3.3 }, size = { 0.12, 3.0, 0.12 }, color = { 0.6, 0.63, 0.68 }, mirror = true },
  { "box", at = { 1.35, 1.85, -3.3 }, size = { 0.12, 3.0, 0.12 }, color = { 0.6, 0.63, 0.68 }, mirror = true },
  { "box", at = { 0, 3.35, 0 }, size = { 3.0, 0.15, 7 }, color = { 0.86, 0.88, 0.9 } },
  { "box", at = { 0, 1.0, 3.1 }, size = { 1.2, 1.0, 0.6 }, color = { 0.45, 0.48, 0.53 } }, -- (the driver's desk)
}
local GLOW = {
  { "box", at = { 0, 3.26, 0 }, size = { 2.4, 0.04, 6.2 }, color = { 0.85, 0.92, 1 } }, -- the canopy's light
  { "box", at = { 1.4, 0.4, 0 }, size = { 0.04, 0.08, 6.8 }, color = { 0.3, 1, 0.5 }, mirror = true }, -- (green: waiting)
  { "box", at = { 0.9, 0.35, 3.52 }, size = { 0.3, 0.15, 0.02 }, color = { 1, 0.95, 0.8 }, mirror = true }, -- lamps
  { "box", at = { 0, 1.52, 3.0 }, size = { 1.0, 0.04, 0.4 }, color = { 0.3, 0.8, 1 } }, -- (the desk's screen)
}

-- The tram's stops in a layout, in order ({fixture, ...}), or nil when it has none.
function tram.stops(layout)
  local out = {}
  for _, f in ipairs(layout.fixtures) do if f[1] == "tram" then out[#out + 1] = f end end
  return #out > 0 and out or nil
end

-- Where stop f's car waits: {x, z, dz, dx} (dx, dz: the unit way along its line, towards the next stop).
function tram.car_at(layout, f)
  local to = interior.next_stop(layout, f)
  local dx, dz = to[2] - f[2], to[3] - f[3] -- (lines run along x or z: the way is the larger)
  if math.abs(dz) >= math.abs(dx) then dx, dz = 0, dz < 0 and -1 or 1 else dx, dz = dx < 0 and -1 or 1, 0 end
  return { f[2] + dx * tram.BACK, f[3] + dz * tram.BACK, dz, dx }
end

-- Where the visor points (on foot in a doll: chain.walk_layout), or nil: what the journal asks for next. At Harbour
-- without a contract, the mission board; with one, the tram stop until the Jump Ship's ramp is nearer. {x, z, label}.
function tram.waypoint(layout, walk, kind, contract)
  if kind ~= "harbour" or not walk or walk.docked or walk.ride then return nil end
  local function nearest(name)
    local best, found = math.huge, nil
    for _, f in ipairs(layout.fixtures) do
      if f[1] == name then
        local d = (f[2] - walk.x) ^ 2 + (f[3] - walk.z) ^ 2
        if d < best then best, found = d, f end
      end
    end
    return found, math.sqrt(best)
  end
  if not contract then
    local b = nearest("board")
    return b and { b[2], b[3], "MISSION BOARD" }
  end
  local ramp, to_ramp = nearest("ramp")
  local stop, to_stop = nearest("tram")
  if ramp and (not stop or to_ramp < to_stop + 300) then return { ramp[2], ramp[3], "RAMP" } end
  return stop and { stop[2], stop[3], "TRAM" }
end

-- Draws the rails, a car waiting at every stop and, riding, the car that carries the Commander (frame: the doll's
-- interior frame, chain.interior_frame). Returns how many cars were drawn.
function tram.draw(state, layout, frame, walk)
  local stops = tram.stops(layout)
  if not stops then return 0 end
  state.car = state.car or fk.gfx.mesh(hull.build(CAR, 1))
  state.glow = state.glow or fk.gfx.mesh(hull.build(GLOW, 1))
  if not state.rails or state.layout ~= layout then -- (the rails: two lit strips from each stop's car to the next's)
    local parts, prev = {}, {}
    for _, f in ipairs(stops) do -- (each line's stretches once: from each stop to the one after it, not back round)
      local p = prev[f.line or ""]
      if p then
        local a, b = tram.car_at(layout, p), tram.car_at(layout, f)
        for side = -1, 1, 2 do -- (beside the line: across its way)
          local ox, oz = a[3] * side * 0.8, -a[4] * side * 0.8
          parts[#parts + 1] = { "strut", from = { a[1] + ox, 0.03, a[2] + oz }, to = { b[1] + ox, 0.03, b[2] + oz }, size = { 0.12, 0.06 }, color = { 0.45, 0.7, 0.9 } }
        end
      end
      prev[f.line or ""] = f
    end
    state.rails, state.layout = #parts > 0 and fk.gfx.mesh(hull.build(parts, 1)) or false, layout
  end
  local m = require("chain").frame_matrix(frame)
  for _, slice in ipairs(layout.length > 400 and { "local", "planetary" } or { "local" }) do -- (rails kilometres long)
    if state.rails then fk.gfx.draw(state.rails, m, { emission = { 1.5, 1.5, 1.5 }, emissive_colors = true, indoor = true, slice = slice }) end
  end
  local n = 0
  local function car(x, z, dx, dz)
    local at = mat4.multiply(m, mat4.multiply(mat4.translation(x, 0, z), mat4.rotation_y(math.atan(dx or 0, dz or 1))))
    fk.gfx.draw(state.car, at, { roughness = 0.5, metalness = 0.4, indoor = true, slice = "local" })
    fk.gfx.draw(state.glow, at, { emission = { 2, 2, 2 }, emissive_colors = true, indoor = true, slice = "local" })
    n = n + 1
  end
  for _, f in ipairs(stops) do
    local c = tram.car_at(layout, f)
    local near = walk.ride and math.abs(walk.z - f[3]) + math.abs(walk.x - f[2]) < tram.BACK * 2
    if not near then car(c[1], c[2], c[4], c[3]) end -- (riding: that car has left with them)
  end
  if walk.ride then car(walk.x, walk.z, walk.ride[1] - walk.x, walk.ride[2] - walk.z) end
  return n
end

return tram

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

-- The Jump Ship's keel car (the keel line): 24 m long, rows of seats under a glass roof on ribs, lit along its sill.
local KEEL_CAR, KEEL_GLOW = {
  { "box", at = { 0, 0.35, 0 }, size = { 3.4, 0.3, 24 }, color = { 0.86, 0.88, 0.9 } },
  { "box", at = { 0, 0.12, 0 }, size = { 2.6, 0.24, 24.4 }, color = { 0.3, 0.32, 0.36 } },
  { "box", at = { 1.65, 0.9, 0 }, size = { 0.1, 1.0, 24 }, color = { 0.78, 0.8, 0.84 }, mirror = true }, -- (the sides, waist high)
  { "box", at = { 0, 1.5, 12.05 }, size = { 3.4, 2.4, 0.1 }, color = { 0.78, 0.8, 0.84 } }, -- (the nose and tail)
  { "box", at = { 0, 1.5, -12.05 }, size = { 3.4, 2.4, 0.1 }, color = { 0.78, 0.8, 0.84 } },
  { "box", at = { 0, 3.3, 0 }, size = { 0.12, 0.12, 24 }, color = { 0.6, 0.63, 0.68 } }, -- (the roof's spine)
}, {
  { "box", at = { 1.6, 0.42, 0 }, size = { 0.04, 0.08, 23.6 }, color = { 0.3, 0.8, 1 }, mirror = true }, -- (blue: the keel line)
  { "box", at = { 0, 3.2, 0 }, size = { 0.3, 0.04, 23 }, color = { 0.85, 0.92, 1 } },
  { "box", at = { 0.9, 0.5, 12.1 }, size = { 0.4, 0.2, 0.02 }, color = { 1, 0.95, 0.8 }, mirror = true },
}
for z = -10.5, 10.6, 3 do -- ribs over the glass roof, and a pair of seats either side of the aisle
  KEEL_CAR[#KEEL_CAR + 1] = { "strut", from = { 1.65, 1.4, z }, to = { 0, 3.3, z }, size = { 0.1, 0.1 }, color = { 0.6, 0.63, 0.68 }, mirror = true }
  KEEL_CAR[#KEEL_CAR + 1] = { "box", at = { 1.0, 0.75, z + 1 }, size = { 1.0, 0.5, 0.6 }, color = { 0.4, 0.45, 0.52 }, mirror = true }
  KEEL_CAR[#KEEL_CAR + 1] = { "box", at = { 1.0, 1.15, z + 1.3 }, size = { 1.0, 0.8, 0.12 }, color = { 0.4, 0.45, 0.52 }, mirror = true }
end

-- A lift's cabin: a glass box on a frame, drawn round the Commander as it carries them (main.lua).
tram.CABIN, tram.CABIN_GLOW = {
  { "box", at = { 0, -0.05, 0 }, size = { 3, 0.1, 3 }, color = { 0.55, 0.58, 0.62 } },
  { "box", at = { 0, 3.05, 0 }, size = { 3, 0.1, 3 }, color = { 0.7, 0.72, 0.76 } },
  { "box", at = { 1.45, 1.5, 1.45 }, size = { 0.1, 3, 0.1 }, color = { 0.7, 0.72, 0.76 }, mirror = true },
  { "box", at = { 1.45, 1.5, -1.45 }, size = { 0.1, 3, 0.1 }, color = { 0.7, 0.72, 0.76 }, mirror = true },
  { "box", at = { 1.45, 1.0, 0 }, size = { 0.06, 0.06, 2.9 }, color = { 0.7, 0.72, 0.76 }, mirror = true }, -- (rails)
}, { { "box", at = { 0, 2.98, 0 }, size = { 2.6, 0.03, 0.2 }, color = { 0.5, 0.85, 1 } } }

-- The express lift's shaft (fix-jump-ship-scale), 100 m of it along +z from its ring: four rails and a ring frame with
-- a lit band. tram.shaft(path, eye) -> the matrices of the pieces to draw round the rider on the leg of the lift's way
-- (chain.lift_path) nearest the eye: 200 m behind and ahead, snapped to the rings so they stand still as it rides.
local RAIL = { 0.62, 0.65, 0.7 }
tram.SHAFT, tram.SHAFT_GLOW = {
  { "box", at = { 1.75, 1.75, 50 }, size = { 0.12, 0.12, 100 }, color = RAIL, mirror = true },
  { "box", at = { 1.75, -1.75, 50 }, size = { 0.12, 0.12, 100 }, color = RAIL, mirror = true },
  { "box", at = { 0, 1.75, 0 }, size = { 3.6, 0.15, 0.3 }, color = RAIL }, { "box", at = { 0, -1.75, 0 }, size = { 3.6, 0.15, 0.3 }, color = RAIL },
  { "box", at = { 1.75, 0, 0 }, size = { 0.15, 3.6, 0.3 }, color = RAIL, mirror = true },
}, {
  { "box", at = { 0, 1.66, 0 }, size = { 3.2, 0.04, 0.12 }, color = { 0.5, 0.85, 1 } }, { "box", at = { 0, -1.66, 0 }, size = { 3.2, 0.04, 0.12 }, color = { 0.5, 0.85, 1 } },
  { "box", at = { 1.66, 0, 0 }, size = { 0.04, 3.2, 0.12 }, color = { 0.5, 0.85, 1 }, mirror = true },
}
tram.SHAFT_WALLS = { -- (up the shaft: through the hull's own plates, which nobody should see from within)
  { "box", at = { 1.9, 0, 50 }, size = { 0.1, 3.9, 100 }, color = { 0.42, 0.46, 0.54 }, mirror = true },
  { "box", at = { 0, 1.9, 50 }, size = { 3.9, 0.1, 100 }, color = { 0.42, 0.46, 0.54 } }, { "box", at = { 0, -1.9, 50 }, size = { 3.9, 0.1, 100 }, color = { 0.42, 0.46, 0.54 } },
}

function tram.shaft(path, eye)
  local best, near
  for i = 2, #path do -- the leg the rider is on: the one nearest the eye
    local a, b = path[i - 1], path[i]
    local d = { b[1] - a[1], b[2] - a[2], b[3] - a[3] }
    local len = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
    if len > 1 then
      local u = { d[1] / len, d[2] / len, d[3] / len }
      local e = { eye[1] - a[1], eye[2] - a[2], eye[3] - a[3] }
      local s = math.max(0, math.min(len, e[1] * u[1] + e[2] * u[2] + e[3] * u[3]))
      local off = (e[1] - u[1] * s) ^ 2 + (e[2] - u[2] * s) ^ 2 + (e[3] - u[3] * s) ^ 2
      if not near or off < near then best, near = { a = a, u = u, len = len, s = s }, off end
    end
  end
  local out = {}
  if not best then return out end
  local u = best.u
  local x = math.abs(u[2]) > 0.9 and { 1, 0, 0 } or { u[3], 0, -u[1] } -- (across: level; up the shaft, the hull's x)
  local y = { u[2] * x[3] - u[3] * x[2], u[3] * x[1] - u[1] * x[3], u[1] * x[2] - u[2] * x[1] }
  local base = math.floor(best.s / 100) * 100
  for i = -2, 2 do
    local z0 = base + i * 100
    local k = math.min(1, (best.len + 3 - z0) / 100) -- (the last piece ends at the lift's stop)
    if z0 >= 0 and k > 0 then
      local a = best.a
      out[#out + 1] = { x[1], x[2], x[3], 0, y[1], y[2], y[3], 0, u[1] * k, u[2] * k, u[3] * k, 0,
        a[1] + u[1] * z0, a[2] + u[2] * z0 - 0.15, a[3] + u[3] * z0, 1 }
    end
  end
  return out
end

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
  if walk and layout.hull_true and kind == "jump_ship" then return require("dolls.jump_ship_interior").waypoint(walk, contract) end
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
  if ramp and (not stop or to_ramp < to_stop + 300) then return { ramp[2], ramp[3], "BOARDING LIFT" } end
  return stop and { stop[2], stop[3], "TRAM" }
end

-- Draws the rails, a car waiting at every stop and, riding, the car that carries the Commander (frame: the doll's
-- interior frame, chain.interior_frame). Returns how many cars were drawn.
function tram.draw(state, layout, frame, walk)
  local stops = tram.stops(layout)
  if not stops then return 0 end
  state.car = state.car or fk.gfx.mesh(hull.build(CAR, 1))
  state.glow = state.glow or fk.gfx.mesh(hull.build(GLOW, 1))
  state.keel = state.keel or fk.gfx.mesh(hull.build(KEEL_CAR, 1))
  state.keel_glow = state.keel_glow or fk.gfx.mesh(hull.build(KEEL_GLOW, 1))
  if not state.rails or state.layout ~= layout then -- (the rails: two lit strips from each stop's car to the next's)
    -- (fix-jump-ship-scale: a mesh for each stretch, round its own middle: rails kilometres from the doll's origin keep
    -- their precision; the draw puts the middle back in its matrix, in double)
    local list, prev = {}, {}
    for _, f in ipairs(stops) do -- (each line's stretches once: from each stop to the one after it, not back round)
      local p = prev[f.line or ""]
      if p then
        local a, b = tram.car_at(layout, p), tram.car_at(layout, f)
        local mx, mz, parts = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, {}
        for side = -1, 1, 2 do -- (beside the line: across its way)
          local ox, oz = a[3] * side * 0.8, -a[4] * side * 0.8
          parts[#parts + 1] = { "strut", from = { a[1] + ox - mx, 0.03, a[2] + oz - mz }, to = { b[1] + ox - mx, 0.03, b[2] + oz - mz },
            size = { 0.12, 0.06 }, color = { 0.45, 0.7, 0.9 } }
        end
        list[#list + 1] = { mesh = fk.gfx.mesh(hull.build(parts, 1)), at = { mx, mz } }
      end
      prev[f.line or ""] = f
    end
    state.rails, state.layout = list, layout
  end
  local m = require("chain").frame_matrix(frame)
  for _, slice in ipairs(layout.length > 400 and { "local", "planetary" } or { "local" }) do -- (rails kilometres long)
    for _, r in ipairs(state.rails) do
      fk.gfx.draw(r.mesh, mat4.multiply(m, mat4.translation(r.at[1], 0, r.at[2])), { emission = { 1.5, 1.5, 1.5 }, emissive_colors = true, indoor = true, slice = slice })
    end
  end
  local n = 0
  local function car(x, z, dx, dz, keel)
    local at = mat4.multiply(m, mat4.multiply(mat4.translation(x, 0, z), mat4.rotation_y(math.atan(dx or 0, dz or 1))))
    fk.gfx.draw(keel and state.keel or state.car, at, { roughness = 0.5, metalness = 0.4, indoor = true, slice = "local" })
    fk.gfx.draw(keel and state.keel_glow or state.glow, at, { emission = { 2, 2, 2 }, emissive_colors = true, indoor = true, slice = "local" })
    n = n + 1
  end
  for _, f in ipairs(stops) do
    local c = tram.car_at(layout, f)
    local near = walk.ride and math.abs(walk.z - f[3]) + math.abs(walk.x - f[2]) < tram.BACK * 2
    if not near then car(c[1], c[2], c[4], c[3], f.line == "keel") end -- (riding: that car has left with them)
  end
  if walk.ride then car(walk.x, walk.z, walk.ride[1] - walk.x, walk.ride[2] - walk.z, walk.ride.line == "keel") end
  return n
end

return tram

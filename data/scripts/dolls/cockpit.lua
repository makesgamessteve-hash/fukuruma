-- Cockpits and bridges (cockpits spec, add-detailed-cockpits design): the cabin around a doll's seat, its seat, consoles
-- and instruments sized for the Commander as a person (fix-jump-ship-scale), from the Walker's cab to the Jump Ship's
-- bridge. A doll's definition gives
-- cockpit = {width, height, depth (metres), posts (window posts), screens (text monitors on the main panel), color,
-- open (no cabin round it: the consoles, the seat and the bridge's furniture stand in a hall of the doll's own),
-- trim, instruments}; instruments lists what sits on the cabin's surfaces ({kind, on = surface, at = {u, v} metres
-- along it, options}: dolls/instruments.lua). Built from hull parts (dolls/hull.lua) in metres around the eye: x
-- across (+x on the left), y up, z forward to the windows. The screens show what the doll knows, drawn where they
-- appear on screen; levers, sticks, needles and lamps follow the doll's steering and state (presentation).
local hull = require("dolls.hull")
local mat4 = require("mat4")

local cockpit = {}

cockpit.FLOOR = 2.7 -- metres from a doll's seat point (its definition's seat) down to its cabin's floor
cockpit.EYE = 1.2 -- metres above the floor: a seated person's eye (chain.seat puts it there)
cockpit.G = cockpit.EYE / cockpit.FLOOR -- the seat, consoles and instruments: a person's, from the 3.6 m suit's
cockpit.LOOK = math.rad(110) -- how far the head turns left or right of the doll's front in the seat

cockpit.SLOPE = math.rad(55) -- how steeply the main panel leans back from the window sill
cockpit.PANEL = 1.2 -- metres from the main panel's top edge to its lower one
cockpit.OVERHEAD = 1.9 -- the overhead panel hangs at most this far over the eye (on struts under a high ceiling)
-- (these three, and the consoles' places below, as laid out for the suit: scaled by cockpit.G round the eye)

-- The cabin's surfaces that hold instruments (add-detailed-cockpits design): each {origin, right, up, normal} in
-- metres around the eye; right is to the Commander's right (-x), up runs along the surface, normal comes out of it.
function cockpit.anchors(c)
  local G = cockpit.G
  local w, h, d, y0 = c.width, c.height, c.depth, -cockpit.EYE
  local front = math.max(d * 0.35, 3.6) -- (the window wall: the cabin keeps its room)
  local reach = front * G -- (where the main panel's top edge comes: in a seated person's reach, the console out to the wall)
  local span = math.min(w * 0.8, math.max(5.5, c.screens * 2)) * G -- the main panel: about 0.9 m for each screen
  local L, sa, ca = cockpit.PANEL * G, math.sin(cockpit.SLOPE), math.cos(cockpit.SLOPE)
  local k, big = (c.scale or 1.25) * G, 1.4 * G -- (the instrument kit's metres times these: a person's keys and dials)
  local top = { 0, -0.55 * G, reach - 0.3 * G }
  local R = { -1, 0, 0 }
  local t = math.rad(20)
  return {
    panel = { origin = { 0, top[2] - L / 2 * sa, top[3] - L / 2 * ca }, right = R, up = { 0, sa, ca }, normal = { 0, ca, -sa }, w = span, h = L, k = k },
    shield = { origin = { 0, -0.43 * G, reach - 0.21 * G }, right = R, up = { 0, 0, 1 }, normal = { 0, 1, 0 }, w = span, h = 0.3 * G, k = k },
    pedestal = { origin = { 0, -1.5 * G, (0.5 * G + top[3] - L * ca) / 2 }, right = R, up = { 0, 0, 1 }, normal = { 0, 1, 0 }, w = 1.0 * G, h = top[3] - L * ca - 0.5 * G, k = 1.25 * G },
    left = { origin = { 1.6 * G, -1.25 * G, 0.7 * G }, right = R, up = { 0, 0, 1 }, normal = { 0, 1, 0 }, w = 1.1 * G, h = 3.4 * G, k = big },
    right = { origin = { -1.6 * G, -1.25 * G, 0.7 * G }, right = R, up = { 0, 0, 1 }, normal = { 0, 1, 0 }, w = 1.1 * G, h = 3.4 * G, k = big },
    overhead = { origin = { 0, math.min(y0 + h - 0.4, cockpit.OVERHEAD * G), 0.6 * G }, right = R, up = { 0, math.sin(t), -math.cos(t) }, normal = { 0, -math.cos(t), -math.sin(t) }, w = 2.8 * G, h = 2.0 * G, k = big },
    floor = { origin = { 0, y0 + 0.02, 1.7 * G }, right = R, up = { 0, 0, 1 }, normal = { 0, 1, 0 }, w = 1.6 * G, h = 1.0 * G, k = big },
    front = front, span = span, top = top,
  }
end

-- The cabin's shell (metres, eye at the origin): walls, windows, the consoles' bodies, the seat; and its plain lights.
function cockpit.parts(c, id)
  local w, h, d, y0 = c.width, c.height, c.depth, -cockpit.EYE
  local col, trim = c.color or { 0.8, 0.82, 0.85 }, c.trim or { 0.56, 0.58, 0.62 } -- (visual-style: pale consoles)
  local a = cockpit.anchors(c)
  local G = cockpit.G
  local front, sill, head, span = a.front, 2.2 * G, 0.6, a.span -- (the sill under a seated person's eye)
  local wall = c.open and a.top[3] + 0.3 * G or front -- (the console out to the windows; on an open bridge it ends behind its panel)
  local def = id and require("dolls").by_id[id]
  local st = def and def.style and d > 8 and def.style -- (interior/style.lua: the big bridges in the Makers' shell)
  if st then col = { 0.72, 0.74, 0.77 } end
  local low = a.top[2] - cockpit.PANEL * math.sin(cockpit.SLOPE) -- (the main panel's lower edge)
  local lowz = a.top[3] - cockpit.PANEL * math.cos(cockpit.SLOPE)
  local oy = a.overhead.origin[2]
  local parts = {
    { "box", at = { 0, y0 - 0.05, front - d / 2 }, size = { w, 0.1, d }, color = trim }, -- floor
    { "box", at = { 0, y0 + h, front - d / 2 }, size = { w, 0.1, d }, color = col, shell = true }, -- ceiling
    -- the back wall, its doorway into the doll's corridor (interior.lua) 3 m wide and 2.4 m high
    { "box", at = { (w / 2 + 1.5) / 2, y0 + h / 2, front - d }, size = { w / 2 - 1.5, h, 0.1 }, color = col, mirror = true, shell = true },
    { "box", at = { 0, y0 + (h + 2.4) / 2, front - d }, size = { 3, h - 2.4, 0.1 }, color = col, shell = true },
    { "box", at = { w / 2, y0 + h / 2, front - d / 2 }, size = { 0.1, h, d }, color = col, mirror = true, shell = true }, -- sides
    { "box", at = { 0, y0 + sill / 2, front }, size = { w, sill, 0.15 }, color = col, shell = true }, -- below the windows
    { "box", at = { 0, y0 + h - head / 2, front }, size = { w, head, 0.15 }, color = col, shell = true }, -- above them
    -- the main panel's body under its sloped face, and the glare shield over its top edge
    { "box", at = { 0, (y0 + low) / 2, (lowz + wall) / 2 }, size = { span, low - y0, wall - lowz }, color = col },
    { "box", at = { 0, a.top[2] + 0.06 * G, (a.top[3] - 0.12 * G + wall) / 2 }, size = { span + 0.2 * G, 0.1 * G, wall - a.top[3] + 0.12 * G }, color = trim },
    -- the centre pedestal, the side consoles at the armrests, the overhead panel's housing
    { "box", at = { 0, (y0 - 1.52 * G) / 2, (0.5 * G + lowz) / 2 }, size = { 1.0 * G, -1.52 * G - y0, lowz - 0.5 * G }, color = trim },
    { "box", at = { 1.6 * G, (y0 - 1.27 * G) / 2, 0.7 * G }, size = { 1.1 * G, -1.27 * G - y0, 3.4 * G }, color = trim, mirror = true },
    { "box", at = { 0, oy + 0.25 * G, 0.6 * G }, size = { 3.0 * G, 0.3 * G, 2.2 * G }, color = trim },
    -- the seat: a pedestal, a cushion, a back with a headrest, and armrests (a person's)
    { "lathe", at = { 0, y0, -0.5 * G }, axis = "y", stations = { { 0, 0.45 * G }, { 0.15 * G, 0.4 * G }, { 0.75 * G, 0.2 * G } }, sides = 10, cap = true, color = trim },
    { "taper", at = { 0, y0 + 0.9 * G, -0.5 * G }, size = { 1.6 * G, 0.25 * G, 1.5 * G }, top = { 1.5 * G, 1.4 * G }, color = { 0.38, 0.42, 0.48 } },
    { "taper", at = { 0, y0 + 2.1 * G, -1.25 * G }, size = { 1.6 * G, 2.0 * G, 0.25 * G }, top = { 1.3 * G, 0.25 * G }, color = { 0.38, 0.42, 0.48 } },
    { "box", at = { 0, y0 + 3.25 * G, -1.3 * G }, size = { 0.8 * G, 0.5 * G, 0.3 * G }, color = { 0.38, 0.42, 0.48 } }, -- (the headrest)
    { "box", at = { 0.9 * G, y0 + 1.25 * G, -0.5 * G }, size = { 0.2 * G, 0.15 * G, 1.3 * G }, color = trim, mirror = true },
    { "box", at = { 0.9 * G, y0 + 1.05 * G, -1.0 * G }, size = { 0.1 * G, 0.3 * G, 0.1 * G }, color = trim, mirror = true },
  }
  if oy + 0.4 * G < y0 + h then -- (under a high ceiling: the overhead panel hangs on struts)
    parts[#parts + 1] = { "box", at = { 1.2 * G, (oy + 0.4 * G + y0 + h) / 2, 0.6 * G }, size = { 0.12, y0 + h - oy - 0.4 * G, 0.12 }, color = trim, mirror = true }
  end
  for i = 0, 3 do -- ribs up the walls and over the ceiling
    local z = front - 0.6 - (d - 1) * i / 3
    parts[#parts + 1] = { "box", at = { w / 2 - 0.12, y0 + h / 2, z }, size = { 0.16, h, 0.2 }, color = trim, mirror = true, shell = true }
    parts[#parts + 1] = { "box", at = { 0, y0 + h - 0.08, z }, size = { w, 0.12, 0.2 }, color = trim, shell = true }
  end
  for i = -2, 2 do -- floor grating
    parts[#parts + 1] = { "box", at = { i * 0.5, y0 + 0.01, front - d / 2 }, size = { 0.05, 0.02, d - 0.4 }, color = { 0.42, 0.44, 0.48 } }
  end
  local lights = { -- strip lights along the ceiling's edges
    { "box", at = { w / 2 - 0.12, y0 + h - 0.3, -0.5 }, size = { 0.08, 0.08, d * 0.6 }, color = { 0.82, 0.9, 1 }, mirror = true, shell = true } }
  for i = 1, c.posts do -- window posts, evenly across the front
    parts[#parts + 1] = { "box", at = { -w / 2 + w * i / (c.posts + 1), y0 + (sill + h - head) / 2, front },
      size = { 0.25, h - sill - head, 0.25 }, color = trim, shell = true }
  end
  local bridge = id and require("dolls.bridges")[id] -- (the bridges, made by hand, round the seat)
  local stations = {}
  if bridge then
    local more, glow
    more, glow, stations = bridge(w, y0, front - d)
    for _, p in ipairs(more) do parts[#parts + 1] = p end
    for _, p in ipairs(glow) do lights[#lights + 1] = p end
  end
  if st and not c.open then
    local more, glow = require("interior.style").bridge(w, h, d, y0, front, st.livery)
    for _, p in ipairs(more) do parts[#parts + 1] = p end
    for _, p in ipairs(glow) do lights[#lights + 1] = p end
  end
  if c.open then -- (an open bridge on a dais in a hall of its own: no walls, windows or ceiling of the cabin's)
    local function keep(list)
      local out = {}
      for _, p in ipairs(list) do if not p.shell then out[#out + 1] = p end end
      return out
    end
    parts, lights = keep(parts), keep(lights)
  end
  return parts, lights, stations or {}
end

-- What a cockpit without its own list gets (a mod's doll): a few of everything.
cockpit.DEFAULT = {
  { "gauge", on = "panel", at = { -0.5, -0.3 }, bind = "speed" }, { "annunciator", on = "panel", at = { 0, -0.3 } },
  { "gauge", on = "panel", at = { 0.5, -0.3 }, bind = "heading" }, { "stick", on = "right", at = { 0.1, 0.6 } },
  { "lever", on = "left", at = { 0.1, 0.6 } }, { "buttons", on = "pedestal", at = { 0, 0 } },
  { "breakers", on = "overhead", at = { 0, 0 } },
}

-- The frame of a spot at = {u, v, out} on surface a, scaled by the surface's k (sizes and positions alike).
local function basis(a, at)
  local k = a.k or 1
  local o, r, u, n, x, y, z = a.origin, a.right, a.up, a.normal, at[1] * k, at[2] * k, (at[3] or 0) * k
  return { r[1] * k, r[2] * k, r[3] * k, 0, u[1] * k, u[2] * k, u[3] * k, 0, n[1] * k, n[2] * k, n[3] * k, 0,
    o[1] + r[1] * x + u[1] * y + n[1] * z, o[2] + r[2] * x + u[2] * y + n[2] * z, o[3] + r[3] * x + u[3] * y + n[3] * z, 1 }
end

-- Appends hull parts, built in a frame m (a column-major 4x4), to mesh table out.
local function bake(out, parts, m)
  if #parts == 0 then return end
  local mesh, n = hull.build(parts, 1), #out.positions
  for i = 1, #mesh.positions, 3 do
    local x, y, z = mesh.positions[i], mesh.positions[i + 1], mesh.positions[i + 2]
    out.positions[n + i] = m[1] * x + m[5] * y + m[9] * z + m[13]
    out.positions[n + i + 1] = m[2] * x + m[6] * y + m[10] * z + m[14]
    out.positions[n + i + 2] = m[3] * x + m[7] * y + m[11] * z + m[15]
    out.colors[n + i], out.colors[n + i + 1], out.colors[n + i + 2] = mesh.colors[i], mesh.colors[i + 1], mesh.colors[i + 2]
  end
  for _, v in ipairs(mesh.indices) do out.indices[#out.indices + 1] = v + n // 3 end
end

local function empty() return { positions = {}, colors = {}, indices = {} } end

-- A cockpit's instruments, laid out (the text monitors across the main panel's upper half, then the doll's list):
-- {static, glow, blink = {a, b}, states, moving, spots} as mesh tables and frames, in metres around the eye.
function cockpit.layout(c)
  local a, kit = cockpit.anchors(c), require("dolls.instruments")
  local out = { static = empty(), glow = empty(), blink = { empty(), empty() }, states = {}, moving = {}, spots = {} }
  local list = {}
  local k = a.panel.k
  for i = 1, c.screens do -- the text monitors, side by side along the top of the main panel (in its scaled units)
    local each = a.span / c.screens
    list[#list + 1] = { "monitor", on = "panel", at = { (-a.span / 2 + each * (i - 0.5)) / k, 0.3 * cockpit.G / k }, w = each * 0.86 / k, h = 0.44 * cockpit.G / k, text = i }
  end
  for _, spec in ipairs(c.instruments or cockpit.DEFAULT) do list[#list + 1] = spec end
  for i, spec in ipairs(list) do
    local build, anchor = kit[spec[1]], a[spec.on or "panel"]
    if type(build) ~= "function" or spec[1] == "COLORS" then error("cockpit: instrument " .. i .. " has an unknown kind '" .. tostring(spec[1]) .. "'", 2) end
    if not anchor then error("cockpit: instrument " .. i .. " (" .. spec[1] .. ") is on an unknown surface '" .. tostring(spec.on) .. "'", 2) end
    local copies = spec.mirror and { 1, -1 } or { 1 }
    for _, side in ipairs(copies) do
      local m = basis(anchor, { (spec.at or { 0, 0 })[1] * side, (spec.at or { 0, 0 })[2], spec.raise or 0 })
      local o = build(spec)
      bake(out.static, o.parts, m)
      bake(out.glow, o.glow, m)
      bake(out.blink[1], o.blink[1], m)
      bake(out.blink[2], o.blink[2], m)
      for _, st in ipairs(o.states) do
        local items = {}
        for k, item in ipairs(st.items) do
          items[k] = empty()
          bake(items[k], item, m)
        end
        out.states[#out.states + 1] = { bind = st.bind, fraction = st.fraction, items = items }
      end
      for _, mv in ipairs(o.moving) do
        local mesh = hull.build(mv.parts, 1)
        out.moving[#out.moving + 1] = { mesh = mesh, base = mat4.multiply(m, mat4.translation(mv.pivot[1], mv.pivot[2], mv.pivot[3])),
          motion = mv.motion, glow = mv.glow }
      end
      for _, sp in ipairs(o.spots) do
        local x, y, z = mat4.apply(m, sp[1], sp[2], sp[3])
        out.spots[sp.screen] = { x, y, z, sp[4] * (anchor.k or 1), sp[5] * (anchor.k or 1) * math.abs(anchor.up[2]) }
      end
    end
  end
  return out
end

-- Where each listed instrument lies on its surface, in the surface's scaled units: {i, kind, on, u0, u1, v0, v1}
-- (the text monitors first). For the layout check: everything on its surface, nothing overlapping.
function cockpit.footprints(c)
  local a, kit, out = cockpit.anchors(c), require("dolls.instruments"), {}
  local list = {}
  for i = 1, c.screens do
    local each = a.span / c.screens
    list[#list + 1] = { "monitor", on = "panel", at = { (-a.span / 2 + each * (i - 0.5)) / a.panel.k, 0.3 * cockpit.G / a.panel.k }, w = each * 0.86 / a.panel.k, h = 0.44 * cockpit.G / a.panel.k }
  end
  for _, spec in ipairs(c.instruments or cockpit.DEFAULT) do list[#list + 1] = spec end
  for i, spec in ipairs(list) do
    local o, all = kit[spec[1]](spec), {}
    for _, group in ipairs({ o.parts, o.glow, o.blink[1], o.blink[2] }) do for _, p in ipairs(group) do all[#all + 1] = p end end
    for _, st in ipairs(o.states) do for _, item in ipairs(st.items) do for _, p in ipairs(item) do all[#all + 1] = p end end end
    local mesh = hull.build(all, 1)
    local u0, u1, v0, v1 = math.huge, -math.huge, math.huge, -math.huge
    for j = 1, #mesh.positions, 3 do
      u0, u1 = math.min(u0, mesh.positions[j]), math.max(u1, mesh.positions[j])
      v0, v1 = math.min(v0, mesh.positions[j + 1]), math.max(v1, mesh.positions[j + 1])
    end
    for _, side in ipairs(spec.mirror and { 1, -1 } or { 1 }) do
      local at = spec.at or { 0, 0 }
      out[#out + 1] = { i, spec[1], spec.on or "panel", at[1] * side + u0, at[1] * side + u1, at[2] + v0, at[2] + v1 }
    end
  end
  return out, a
end

-- What the controls show (presentation): the doll's steering and state as named values. throttle, turn, lift, the
-- tracks: -1..1 (turn > 0: to the left); speed, altitude, heading, charge: 0..1; climb: -1..1; steep, auto: true or
-- false; hold:<kind>: how many aboard; time: seconds. A missing doll reads all at rest.
function cockpit.readout(d, now)
  local r = { throttle = 0, turn = 0, lift = 0, speed = 0, altitude = 0, heading = 0, climb = 0, charge = 1, jump = 0, time = now or 0 }
  if not d then return r end
  local def = require("dolls").by_id[d.kind]
  local ctl, drive = def.controller or {}, d.drive or {}
  r.throttle, r.turn, r.lift = drive.throttle or 0, drive.turn or 0, drive.lift or 0
  r.speed = ctl.speed and math.min(1, math.abs(d.speed or 0) / ctl.speed) or 0
  if d.auto then r.throttle = r.speed end -- (the autopilot drives: the levers follow its speed)
  r.climb = r.lift
  r.track_left, r.track_right = math.max(-1, math.min(1, r.throttle - r.turn)), math.max(-1, math.min(1, r.throttle + r.turn))
  r.heading = ((d.yaw or 0) / (2 * math.pi)) % 1
  if def.place == "sky" then
    local up = (d.y or 0) - require("chain").ground(d.x or 0, d.z or 0)
    r.altitude = math.max(0, math.min(1, up / ((ctl.min_altitude or 1000) * 4)))
  elseif def.place == "orbit" then r.altitude = 0.6 end
  r.steep, r.auto = d.steep == true, d.auto ~= nil
  for kind, n in pairs(d.hold or {}) do r["hold:" .. kind] = n end
  return r
end

local function value(r, bind)
  if bind:sub(1, 1) == "-" then return -value(r, bind:sub(2)) end
  local v = r[bind]
  if v == true then return 1 elseif not v then return 0 end
  return v
end

-- Meshes for a doll kind's cockpit, built once ({shell, glow, blink, states, moving, spots}), or nil for a doll
-- without one.
function cockpit.build(state, def)
  if not def.cockpit then return nil end
  if not state[def.id] then
    local parts, lights, stations = cockpit.parts(def.cockpit, def.id)
    local l = cockpit.layout(def.cockpit)
    bake(l.glow, lights, mat4.identity()) -- (the bridges' lights glow with the screens)
    local function mesh(t) return #t.indices > 0 and fk.gfx.mesh(t) or false end
    local c = { shell = fk.gfx.mesh(hull.build(parts, 1)), panel = mesh(l.static), glow = mesh(l.glow),
      blink = { mesh(l.blink[1]), mesh(l.blink[2]) }, states = {}, moving = {}, spots = l.spots, stations = stations }
    for _, st in ipairs(l.states) do
      local items = {}
      for k, item in ipairs(st.items) do items[k] = item end
      c.states[#c.states + 1] = { bind = st.bind, fraction = st.fraction, items = items, lit = {} } -- (lit[n]: lamps 1..n, built when first shown)
    end
    for _, mv in ipairs(l.moving) do
      c.moving[#c.moving + 1] = { mesh = fk.gfx.mesh(mv.mesh), base = mv.base, motion = mv.motion, glow = mv.glow }
    end
    state[def.id] = c
  end
  return state[def.id]
end

-- How many of a state group's lamps are lit for readout r.
function cockpit.lit(st, r)
  local v = value(r, st.bind)
  local n = st.fraction and math.floor(math.max(0, math.min(1, v)) * #st.items + 0.5) or math.floor(v)
  return math.max(0, math.min(#st.items, n))
end

-- A moving part's frame for readout r: its base, then each motion (turned or slid by its bound value).
function cockpit.pose(mv, r)
  local m = mv.base
  for _, mo in ipairs(mv.motion) do
    local v, range = value(r, mo[3]), mo[4]
    local x
    if mo[3] == "time" then x = v * range[2] -- (a sweep: turns on and on)
    else
      local t = mo.centred and (math.max(-1, math.min(1, v)) + 1) / 2 or math.max(0, math.min(1, v))
      x = range[1] + (range[2] - range[1]) * t
    end
    local step
    if mo[1] == "move" then step = mat4.translation(mo[2] == "x" and x or 0, mo[2] == "y" and x or 0, mo[2] == "z" and x or 0)
    else step = (mo[2] == "x" and mat4.rotation_x or mo[2] == "y" and mat4.rotation_y or mat4.rotation_z)(x) end
    m = mat4.multiply(m, step)
  end
  return m
end

-- Draws the cabin around the eye, turned with the doll (yaw; presentation); indoor: out of the starlight (walked
-- into from the doll's rooms). doll: whose steering and state the controls show (nil: at rest); now: presentation
-- time. Returns the built cockpit, or nil.
function cockpit.draw(state, def, eye, yaw, indoor, doll, now)
  local c = cockpit.build(state, def)
  if not c then return nil end
  local cy, sy = math.cos(yaw or 0), math.sin(yaw or 0)
  local m = { cy, 0, -sy, 0, 0, 1, 0, 0, sy, 0, cy, 0, eye[1], eye[2], eye[3], 1 }
  local r, t = cockpit.readout(doll, now), now or 0
  local plain = { roughness = 0.6, metalness = 0.3, slice = "local", indoor = indoor }
  local function glow(mesh, e, matrix)
    if mesh then fk.gfx.draw(mesh, matrix or m, { roughness = 0.3, emission = { e, e, e }, emissive_colors = true, slice = "local" }) end
  end
  fk.gfx.draw(c.shell, m, plain)
  if c.panel then fk.gfx.draw(c.panel, m, plain) end
  glow(c.glow, 0.6)
  for k, mesh in ipairs(c.blink) do -- two groups of lamps, each blinking at its own pace
    glow(mesh, math.floor(t * (k == 1 and 1.7 or 0.9) + k * 0.4) % 2 == 0 and 1.2 or 0.08)
  end
  for _, st in ipairs(c.states) do
    local n = cockpit.lit(st, r)
    if n > 0 then
      if st.lit[n] == nil then
        local all = empty()
        for k = 1, n do -- (lamps 1..n as one mesh)
          local item, base = st.items[k], #all.positions
          for i, v in ipairs(item.positions) do all.positions[base + i], all.colors[base + i] = v, item.colors[i] end
          for _, v in ipairs(item.indices) do all.indices[#all.indices + 1] = v + base // 3 end
        end
        st.lit[n] = fk.gfx.mesh(all)
      end
      glow(st.lit[n], 1.2)
    end
  end
  for _, mv in ipairs(c.moving) do
    local pm = mat4.multiply(m, cockpit.pose(mv, r))
    if mv.glow then glow(mv.mesh, 0.9, pm) else fk.gfx.draw(mv.mesh, pm, plain) end
  end
  return c
end

-- Where a point lands on the screen (pixels), or nil behind the eye. view, projection: column-major 4x4.
function cockpit.project(p, view, projection, w, h)
  local v = {}
  for r = 1, 4 do v[r] = view[r] * p[1] + view[4 + r] * p[2] + view[8 + r] * p[3] + view[12 + r] end
  local c = {}
  for r = 1, 4 do c[r] = projection[r] * v[1] + projection[4 + r] * v[2] + projection[8 + r] * v[3] + projection[12 + r] * v[4] end
  if c[4] <= 0.01 then return nil end
  return (c[1] / c[4] * 0.5 + 0.5) * w, (0.5 - c[2] / c[4] * 0.5) * h
end

-- Text lines wrapped to width letters: by words, and a word longer than a line breaks with a hyphen. At most rows lines.
function cockpit.wrap(lines, width, rows)
  local out = {}
  for _, line in ipairs(lines) do
    local current = ""
    for word in line:gmatch("%S+") do
      while #word > width do -- (too long for any line: broken with a hyphen, where there is room for one)
        if #current > 0 then out[#out + 1], current = current, "" end
        local cut = width > 1 and width - 1 or width
        out[#out + 1], word = word:sub(1, cut) .. (width > 1 and "-" or ""), word:sub(cut + 1)
      end
      if #current == 0 then current = word
      elseif #current + 1 + #word <= width then current = current .. " " .. word
      else out[#out + 1], current = current, word end
    end
    if #current > 0 then out[#out + 1] = current end
  end
  while #out > rows do out[#out] = nil end
  return out
end

-- The screens' lines: what the doll knows (lines: a list of strings per screen, as many as the cockpit has screens).
-- Drawn as text centred on each screen where it appears, wrapped to the screen's width and height there (8 by 10
-- pixels a letter), so far or small screens show less (presentation). Returns how many screens were seen, and the
-- lines drawn ({centre x, y, letters} each: labels drawn later keep off them).
function cockpit.text(c, eye, lines, view, projection, w, h, color, yaw)
  local seen, cy, sy, placed = 0, math.cos(yaw or 0), math.sin(yaw or 0), {}
  local function at(x, y, z) return { eye[1] + x * cy + z * sy, eye[2] + y, eye[3] - x * sy + z * cy } end
  for i, spot in ipairs(c and c.spots or {}) do
    local p = at(spot[1], spot[2], spot[3])
    local x, y = cockpit.project(p, view, projection, w, h)
    local left = cockpit.project(at(spot[1] - spot[4], spot[2], spot[3]), view, projection, w, h)
    local right = cockpit.project(at(spot[1] + spot[4], spot[2], spot[3]), view, projection, w, h)
    local _, top = cockpit.project(at(spot[1], spot[2] + (spot[5] or 0.4), spot[3]), view, projection, w, h)
    local text = lines[i]
    if x and left and right and top and text and x > 0 and x < w and y > 0 and y < h then
      local fits, rows = math.floor(math.abs(right - left) / 8), math.max(1, math.floor(math.abs(y - top) * 2 / 10))
      if fits >= 3 then
        seen = seen + 1
        local wrapped = cockpit.wrap(text, fits, rows)
        for k, line in ipairs(wrapped) do
          fk.gfx.text(math.floor(x - #line * 4), math.floor(y - #wrapped * 5 + (k - 1) * 10), line, color)
          placed[#placed + 1] = { x, y - #wrapped * 5 + (k - 1) * 10, #line }
        end
      end
    end
  end
  return seen, placed
end

return cockpit

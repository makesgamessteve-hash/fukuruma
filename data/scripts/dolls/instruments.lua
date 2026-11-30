-- The cockpit instrument kit (cockpits spec, add-detailed-cockpits design): each builder makes one instrument from hull
-- parts in its own frame, in metres: x along the surface (to the right as the Commander sees it), y up the surface,
-- z out of it. It returns {parts, glow, blink = {a, b}, states, moving, spots}:
--   parts: drawn plain; glow: lit steadily; blink[1], blink[2]: lamps blinking at two paces;
--   states: {bind, items = {parts of lamp 1, of lamp 2, ...}, fraction}: as many lamps lit as the bound value says;
--   moving: {parts, pivot, motion = {{"rot" or "move", axis, bind, range}, ...}, glow}: turned or slid by bound values;
--   spots: where text goes ({x, y, z, half width, half height}), in order.
-- Bound values are cockpit.readout's (turn > 0 is a turn to the left). A spec gives kind and its own options (size, count, colours, bind); dolls/cockpit.lua places it on a surface.
local instruments = {}

local FRAME, KEY, DARK = { 0.34, 0.36, 0.4 }, { 0.62, 0.64, 0.68 }, { 0.2, 0.22, 0.25 }
local PALE, FACE = { 0.78, 0.8, 0.83 }, { 0.04, 0.09, 0.12 }
local GREEN, AMBER, RED, CYAN, WHITE = { 0.25, 0.95, 0.45 }, { 1, 0.66, 0.2 }, { 1, 0.24, 0.18 }, { 0.3, 0.8, 1 }, { 0.92, 0.94, 0.96 }
instruments.COLORS = { green = GREEN, amber = AMBER, red = RED, cyan = CYAN, white = WHITE }
local LIT = { GREEN, CYAN, AMBER, GREEN, WHITE, CYAN, RED } -- (lit keycaps cycle through these)

local function new() return { parts = {}, glow = {}, blink = { {}, {} }, states = {}, moving = {}, spots = {} } end
local function box(list, at, size, color) list[#list + 1] = { "box", at = at, size = size, color = color } end
local function plate(o, w, h, color) box(o.parts, { 0, 0, -0.02 }, { w, h, 0.04 }, color or FRAME) end
local function hash(i, seed) return (i * 7919 + (seed or 1) * 104729) % 23 end -- (a fixed pattern: which caps are lit)

-- A grid of keycaps on a bezel; some lit, a few blinking.
function instruments.buttons(s)
  local o, rows, cols, p = new(), s.rows or 3, s.cols or 6, s.pitch or 0.07
  plate(o, cols * p + 0.04, rows * p + 0.04)
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      local i, at = r * cols + c, { (c - (cols - 1) / 2) * p, ((rows - 1) / 2 - r) * p, 0.012 }
      local h = hash(i, s.seed)
      if h < 8 then box(h < 2 and o.blink[1 + i % 2] or o.glow, at, { p * 0.72, p * 0.72, 0.024 }, s.color or LIT[i % #LIT + 1])
      else box(o.parts, at, { p * 0.72, p * 0.72, 0.024 }, KEY) end
    end
  end
  return o
end

-- A row of toggle switches, up or down, guards over some, a status lamp over each.
function instruments.switches(s)
  local o, n, p = new(), s.count or 6, s.pitch or 0.06
  plate(o, n * p + 0.04, 0.16)
  for i = 0, n - 1 do
    local x, up = (i - (n - 1) / 2) * p, hash(i, s.seed) % 3 ~= 0
    o.parts[#o.parts + 1] = { "strut", from = { x, -0.02, 0 }, to = { x, up and 0.02 or -0.06, 0.05 }, size = { 0.012, 0.012 }, color = PALE }
    box(o.parts, { x, -0.02, 0.004 }, { 0.03, 0.04, 0.01 }, DARK)
    box(up and o.glow or o.parts, { x, 0.05, 0.004 }, { 0.016, 0.016, 0.01 }, up and (s.color or GREEN) or DARK)
    if s.guards and i % s.guards == 0 then -- (a red guard over the important ones)
      box(o.parts, { x, -0.02, 0.06 }, { 0.044, 0.07, 0.004 }, RED)
    end
  end
  return o
end

-- Rotary knobs with pointer lines, set at different angles.
function instruments.knobs(s)
  local o, n, p = new(), s.count or 3, s.pitch or 0.11
  plate(o, n * p + 0.03, 0.13)
  for i = 0, n - 1 do
    local x, a = (i - (n - 1) / 2) * p, (hash(i, s.seed) / 23 - 0.5) * 4
    o.parts[#o.parts + 1] = { "lathe", axis = "z", at = { x, 0, 0 }, stations = { { 0, 0.04 }, { 0.03, 0.035 }, { 0.045, 0.028 } }, sides = 10, cap = true, color = DARK }
    o.parts[#o.parts + 1] = { "strut", from = { x, 0, 0.047 }, to = { x + math.sin(a) * 0.028, math.cos(a) * 0.028, 0.047 }, size = { 0.006, 0.004 }, color = WHITE }
  end
  return o
end

-- A round gauge: bezel, dark face, ticks, and a needle swept over 270 degrees by the bound value (0..1).
function instruments.gauge(s)
  local o, r = new(), s.r or 0.09
  o.parts[#o.parts + 1] = { "torus", axis = "z", at = { 0, 0, 0.005 }, r = r, tube = r * 0.12, sides = 6, segments = 20, color = FRAME }
  o.glow[#o.glow + 1] = { "lathe", axis = "z", at = { 0, 0, 0 }, stations = { { 0, r }, { 0.004, r } }, sides = 20, cap = true, color = FACE }
  for i = 0, 8 do
    local a = math.rad(-135 + i * 33.75)
    o.glow[#o.glow + 1] = { "box", at = { math.sin(a) * r * 0.82, math.cos(a) * r * 0.82, 0.006 }, size = { r * 0.08, r * 0.08, 0.003 }, color = i >= 7 and RED or WHITE }
  end
  o.moving[1] = { parts = { { "box", at = { 0, r * 0.38, 0 }, size = { r * 0.07, r * 0.76, 0.004 }, color = s.color or AMBER },
    { "ball", at = { 0, 0, 0 }, r = r * 0.1, sides = 6, color = WHITE } }, pivot = { 0, 0, 0.012 }, glow = true,
    motion = { { "rot", "z", s.bind or "speed", { math.rad(135), math.rad(-135) }, centred = s.centred } } }
  return o
end

-- A column of lit segments: as many lit as the bound value fills (0..1), the rest dark.
function instruments.bars(s)
  local o, n, cols, p = new(), s.count or 8, s.cols or 1, 0.03
  for c = 0, cols - 1 do
    local x = (c - (cols - 1) / 2) * 0.05
    plate(o, 0.045, n * p + 0.03)
    local st = { bind = s.bind or "speed", fraction = true, items = {} }
    if type(s.bind) == "table" then st.bind = s.bind[c + 1] end
    for i = 0, n - 1 do
      local at, color = { x, (i - (n - 1) / 2) * p, 0.006 }, i >= n - 2 and RED or i >= n - 4 and AMBER or (s.color or GREEN)
      box(o.parts, at, { 0.032, p * 0.7, 0.008 }, DARK)
      st.items[#st.items + 1] = { { "box", at = { at[1], at[2], 0.011 }, size = { 0.032, p * 0.7, 0.004 }, color = color } }
    end
    o.states[#o.states + 1] = st
  end
  if cols > 1 then o.parts[1] = { "box", at = { 0, 0, -0.02 }, size = { cols * 0.05 + 0.02, n * p + 0.03, 0.04 }, color = FRAME } end
  return o
end

-- An annunciator panel: tiles in colours, some steady, some blinking.
function instruments.annunciator(s)
  local o, rows, cols = new(), s.rows or 2, s.cols or 4
  local tw, th = s.tile or 0.07, (s.tile or 0.07) * 0.6
  plate(o, cols * (tw + 0.01) + 0.03, rows * (th + 0.01) + 0.03)
  local colors = { GREEN, AMBER, CYAN, GREEN, RED, WHITE }
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      local i = r * cols + c
      local at, h = { (c - (cols - 1) / 2) * (tw + 0.01), ((rows - 1) / 2 - r) * (th + 0.01), 0.008 }, hash(i, s.seed)
      box(h < 3 and o.blink[1 + i % 2] or h < 16 and o.glow or o.parts, at, { tw, th, 0.012 }, h < 16 and colors[i % #colors + 1] or DARK)
    end
  end
  return o
end

-- State lamps: count of them, lit for as many as the bound value counts (a hold, the autopilot, a slope too steep).
function instruments.lamps(s)
  local o, n, cols = new(), s.count or 1, s.cols or s.count or 1
  local rows, p = math.ceil(n / cols), s.pitch or 0.07
  plate(o, cols * p + 0.03, rows * p + 0.03)
  local st = { bind = s.bind or "auto", items = {} }
  for i = 0, n - 1 do
    local at = { (i % cols - (cols - 1) / 2) * p, ((rows - 1) / 2 - i // cols) * p, 0.006 }
    box(o.parts, at, { p * 0.7, p * 0.7, 0.01 }, DARK)
    st.items[#st.items + 1] = { { "box", at = { at[1], at[2], 0.012 }, size = { p * 0.7, p * 0.7, 0.004 }, color = s.color or GREEN } }
  end
  o.states[1] = st
  return o
end

-- Rows of circuit breakers: short cylinders, a few pulled out.
function instruments.breakers(s)
  local o, rows, cols, p = new(), s.rows or 3, s.cols or 10, 0.045
  plate(o, cols * p + 0.03, rows * p + 0.03, DARK)
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      local out = hash(r * cols + c, s.seed) == 0 and 0.02 or 0
      o.parts[#o.parts + 1] = { "lathe", axis = "z", at = { (c - (cols - 1) / 2) * p, ((rows - 1) / 2 - r) * p, 0 },
        stations = { { 0, 0.014 }, { 0.016 + out, 0.012 } }, sides = 6, cap = true, color = out > 0 and WHITE or KEY }
    end
  end
  return o
end

-- A keyboard: a grid of small keys, a few lit function keys on top.
function instruments.keyboard(s)
  local o, cols = new(), s.cols or 12
  plate(o, cols * 0.035 + 0.04, 0.2, DARK)
  for r = 0, 3 do
    for c = 0, cols - 1 do box(o.parts, { (c - (cols - 1) / 2) * 0.035, 0.05 - r * 0.035, 0.008 }, { 0.028, 0.028, 0.012 }, KEY) end
  end
  for c = 0, cols - 1, 3 do box(o.glow, { (c - (cols - 1) / 2) * 0.035, 0.085, 0.008 }, { 0.028, 0.018, 0.012 }, LIT[c % #LIT + 1]) end
  return o
end

-- A monitor: a bezel with keys round it and a lit face. text = n: shows chain.screens()'s screen n; otherwise a
-- picture: "chart" (bars), "map" (a grid with tracks) or "list" (lines of text-like strokes).
function instruments.monitor(s)
  local o, w, h = new(), s.w or 1.2, s.h or 0.42
  plate(o, w + 0.08, h + 0.08)
  o.glow[#o.glow + 1] = { "box", at = { 0, 0, 0.004 }, size = { w, h, 0.008 }, color = s.color or { 0.07, 0.17, 0.26 } }
  for i = 0, 5 do -- the bezel keys below the face
    box(o.parts, { (i - 2.5) * w / 6, -h / 2 - 0.025, 0.006 }, { w / 9, 0.025, 0.012 }, KEY)
  end
  local ink = s.ink or CYAN
  if s.text then
    o.spots[1] = { 0, 0, 0.012, w * 0.48, h * 0.46, screen = s.text }
  elseif s.show == "chart" then
    for i = 0, 7 do
      local bh = h * (0.2 + (hash(i, s.seed) / 23) * 0.6)
      box(o.glow, { (i - 3.5) * w / 9, -h * 0.42 + bh / 2, 0.01 }, { w / 12, bh, 0.004 }, i % 3 == 0 and AMBER or ink)
    end
  elseif s.show == "map" then
    for i = -3, 3 do
      box(o.glow, { i * w / 7, 0, 0.01 }, { 0.005, h * 0.9, 0.003 }, { 0.1, 0.3, 0.4 })
      box(o.glow, { 0, i * h / 7, 0.01 }, { w * 0.95, 0.005, 0.003 }, { 0.1, 0.3, 0.4 })
    end
    o.glow[#o.glow + 1] = { "strut", from = { -w * 0.4, -h * 0.3, 0.012 }, to = { w * 0.3, h * 0.25, 0.012 }, size = { 0.008, 0.003 }, color = AMBER }
    box(o.blink[1], { w * 0.3, h * 0.25, 0.013 }, { 0.03, 0.03, 0.003 }, RED)
  else
    for i = 0, 5 do
      local lw = w * (0.3 + (hash(i, s.seed) / 23) * 0.6)
      box(o.glow, { -w * 0.45 + lw / 2, h * 0.36 - i * h / 7, 0.01 }, { lw, h / 16, 0.003 }, i == 0 and AMBER or ink)
    end
  end
  return o
end

-- A radar: a round face with range rings and a sweep turning with time.
function instruments.radar(s)
  local o, r = new(), s.r or 0.2
  o.parts[#o.parts + 1] = { "torus", axis = "z", at = { 0, 0, 0.005 }, r = r, tube = 0.015, sides = 6, segments = 24, color = FRAME }
  o.glow[#o.glow + 1] = { "lathe", axis = "z", at = { 0, 0, 0 }, stations = { { 0, r }, { 0.004, r } }, sides = 24, cap = true, color = { 0.02, 0.1, 0.06 } }
  for k = 1, 3 do o.glow[#o.glow + 1] = { "torus", axis = "z", at = { 0, 0, 0.006 }, r = r * k / 3.4, tube = 0.003, sides = 3, segments = 24, color = { 0.1, 0.5, 0.25 } } end
  for i = 0, 4 do -- contacts
    local a, d = hash(i, s.seed) * 0.9, r * (0.25 + (i % 3) * 0.22)
    box(o.blink[1 + i % 2], { math.cos(a) * d, math.sin(a) * d, 0.008 }, { 0.016, 0.016, 0.003 }, i == 0 and AMBER or GREEN)
  end
  o.moving[1] = { parts = { { "box", at = { 0, r * 0.48, 0 }, size = { 0.008, r * 0.95, 0.003 }, color = GREEN } }, pivot = { 0, 0, 0.01 },
    glow = true, motion = { { "rot", "z", "time", { 0, -(s.rate or 2) } } } } -- (time: the angle grows; range = per second)
  return o
end

-- An attitude display: sky and ground on a disc that banks with the turn, a fixed aircraft symbol over it.
function instruments.horizon(s)
  local o, r = new(), s.r or 0.12
  o.parts[#o.parts + 1] = { "torus", axis = "z", at = { 0, 0, 0.012 }, r = r, tube = r * 0.14, sides = 6, segments = 20, color = FRAME }
  local disc = {}
  for i = 0, 7 do -- strips of the disc, sky above and ground below
    local y = (i - 3.5) / 4 * r
    local half = math.sqrt(math.max(0, r * r - y * y)) * 0.95
    disc[#disc + 1] = { "box", at = { 0, y, 0 }, size = { half * 2, r / 4 + 0.001, 0.004 }, color = i >= 4 and { 0.2, 0.5, 0.95 } or { 0.5, 0.32, 0.12 } }
  end
  disc[#disc + 1] = { "box", at = { 0, 0, 0.002 }, size = { r * 1.8, 0.006, 0.004 }, color = WHITE }
  o.moving[1] = { parts = disc, pivot = { 0, 0, 0.004 }, glow = true, motion = { { "rot", "z", s.bind or "turn", { math.rad(30), math.rad(-30) }, centred = true } } }
  box(o.glow, { 0, 0, 0.016 }, { r * 0.9, 0.012, 0.004 }, AMBER)
  box(o.glow, { 0, -0.012, 0.016 }, { 0.012, 0.03, 0.004 }, AMBER)
  return o
end

-- Levers side by side in a slotted quadrant, tipped forward and back together by the bound value (-1..1 or 0..1).
function instruments.lever(s)
  local o, n, p, len = new(), s.count or 1, s.pitch or 0.08, s.length or 0.22
  plate(o, n * p + 0.06, 0.32, DARK)
  local arms = {}
  for i = 0, n - 1 do
    local x = (i - (n - 1) / 2) * p
    box(o.parts, { x, 0, 0.003 }, { 0.016, 0.26, 0.01 }, { 0.08, 0.08, 0.09 })
    arms[#arms + 1] = { "strut", from = { x, 0, 0 }, to = { x, 0, len }, size = { 0.018, 0.018 }, color = PALE }
    arms[#arms + 1] = { "box", at = { x, 0, len }, size = { p * 0.75, 0.05, 0.05 }, color = (s.colors or {})[i + 1] or DARK }
  end
  local r = s.swing or math.rad(35) -- (forward, away from the Commander, as the value rises)
  o.moving[1] = { parts = arms, pivot = { 0, 0, 0 }, motion = { { "rot", "x", s.bind or "throttle", { r, -r }, centred = s.centred ~= false } } }
  return o
end

-- A control stick in a boot: tipped forward by one value and sideways by another.
function instruments.stick(s)
  local o, len = new(), s.length or 0.3
  o.parts[#o.parts + 1] = { "lathe", axis = "z", at = { 0, 0, 0 }, stations = { { 0, 0.07 }, { 0.04, 0.05 }, { 0.06, 0.025 } }, sides = 8, cap = true, color = DARK }
  local grip = { { "strut", from = { 0, 0, 0 }, to = { 0, 0, len }, size = { 0.028, 0.028 }, color = PALE },
    { "box", at = { 0, -0.01, len + 0.04 }, size = { 0.06, 0.07, 0.11 }, color = DARK },
    { "box", at = { 0, 0.02, len + 0.1 }, size = { 0.025, 0.02, 0.015 }, color = RED } }
  o.moving[1] = { parts = grip, pivot = { 0, 0, 0.04 }, motion = { { "rot", "x", s.bind or "throttle", { math.rad(20), math.rad(-20) }, centred = true },
    { "rot", "y", s.side or "turn", { math.rad(20), math.rad(-20) }, centred = true } } }
  return o
end

-- A yoke: a column out of the panel, pushed in and out by lift, its wheel turned by the turn.
function instruments.yoke(s)
  local o, w = new(), s.w or 0.42
  box(o.parts, { 0, 0, 0.02 }, { 0.16, 0.16, 0.04 }, DARK)
  local wheel = { { "box", at = { 0, 0, 0.18 }, size = { 0.05, 0.05, 0.36 }, color = PALE },
    { "box", at = { 0, 0, 0.36 }, size = { w, 0.05, 0.05 }, color = DARK },
    { "box", at = { w / 2, 0.07, 0.36 }, size = { 0.05, 0.18, 0.05 }, color = DARK },
    { "box", at = { -w / 2, 0.07, 0.36 }, size = { 0.05, 0.18, 0.05 }, color = DARK },
    { "box", at = { 0, 0.03, 0.385 }, size = { 0.08, 0.05, 0.01 }, color = AMBER } }
  o.moving[1] = { parts = wheel, pivot = { 0, 0, 0 }, motion = { { "move", "z", s.lift or "lift", { -0.08, 0.08 }, centred = true },
    { "rot", "z", s.bind or "turn", { math.rad(-45), math.rad(45) }, centred = true } } }
  return o
end

-- Foot pedals: two, pressed opposite ways by the turn.
function instruments.pedals(s)
  local o, gap = new(), s.gap or 0.5
  box(o.parts, { 0, 0, 0.02 }, { gap + 0.4, 0.5, 0.04 }, DARK)
  for side = -1, 1, 2 do
    o.moving[#o.moving + 1] = { parts = { { "box", at = { 0, 0.14, 0.03 }, size = { 0.22, 0.3, 0.03 }, color = KEY },
      { "box", at = { 0, 0.02, 0.06 }, size = { 0.04, 0.04, 0.1 }, color = DARK } }, pivot = { side * gap / 2, -0.12, 0.04 },
      motion = { { "rot", "x", side > 0 and "turn" or "-turn", { math.rad(-15), math.rad(15) }, centred = true } } }
  end
  return o
end

-- An engine telegraph: a drum with a lit dial, its handle swung by the throttle (the walking city's engine orders).
function instruments.telegraph(s)
  local o = new()
  o.parts[#o.parts + 1] = { "lathe", axis = "z", at = { 0, 0, 0 }, stations = { { 0, 0.12 }, { 0.5, 0.1 }, { 0.56, 0.15 }, { 0.62, 0.15 } }, sides = 12, cap = true, color = s.color or PALE }
  for i = 0, 6 do -- the dial's sectors: astern red, stop white, ahead green
    local a = math.rad(-75 + i * 25)
    box(o.glow, { math.sin(a) * 0.11, math.cos(a) * 0.11, 0.625 }, { 0.035, 0.02, 0.004 }, i < 3 and RED or i == 3 and WHITE or GREEN)
  end
  o.moving[1] = { parts = { { "strut", from = { 0, 0, 0 }, to = { 0, 0.16, 0 }, size = { 0.02, 0.02 }, color = DARK },
    { "box", at = { 0, 0.17, 0.02 }, size = { 0.1, 0.03, 0.05 }, color = RED } }, pivot = { 0, 0, 0.64 },
    motion = { { "rot", "z", s.bind or "throttle", { math.rad(75), math.rad(-75) }, centred = true } } }
  return o
end

-- The jump drive's lever: a cage round a heavy lever, and the drive's charge in a row of lamps beside it.
function instruments.jump_lever(s)
  local o = new()
  plate(o, 0.5, 0.5, DARK)
  for _, c in ipairs({ { -0.2, -0.2 }, { 0.2, -0.2 }, { -0.2, 0.2 }, { 0.2, 0.2 } }) do
    o.parts[#o.parts + 1] = { "strut", from = { c[1], c[2], 0 }, to = { c[1], c[2], 0.35 }, size = { 0.02, 0.02 }, color = { 0.95, 0.75, 0.15 } }
  end
  o.parts[#o.parts + 1] = { "box", at = { 0, 0.2, 0.35 }, size = { 0.42, 0.02, 0.02 }, color = { 0.95, 0.75, 0.15 } }
  o.parts[#o.parts + 1] = { "box", at = { 0, -0.2, 0.35 }, size = { 0.42, 0.02, 0.02 }, color = { 0.95, 0.75, 0.15 } }
  o.moving[1] = { parts = { { "strut", from = { 0, 0, 0 }, to = { 0, 0, 0.3 }, size = { 0.04, 0.04 }, color = PALE },
    { "box", at = { 0, 0, 0.32 }, size = { 0.14, 0.07, 0.07 }, color = RED } }, pivot = { 0, 0, 0.02 },
    motion = { { "rot", "x", s.bind or "jump", { math.rad(-30), math.rad(30) } } } }
  local st = { bind = s.charge or "charge", fraction = true, items = {} }
  for i = 0, 9 do
    box(o.parts, { 0.3, -0.2 + i * 0.045, 0 }, { 0.05, 0.03, 0.01 }, DARK)
    st.items[#st.items + 1] = { { "box", at = { 0.3, -0.2 + i * 0.045, 0.007 }, size = { 0.05, 0.03, 0.004 }, color = { 0.7, 0.4, 1 } } }
  end
  o.states[1] = st
  return o
end

-- A head-up display: a thin frame and its glowing symbols (boresight, pitch ladder), no glass to hide the view.
function instruments.hud(s)
  local o, w, h = new(), s.w or 0.6, s.h or 0.4
  for _, x in ipairs({ -w / 2, w / 2 }) do box(o.parts, { x, h / 2, 0 }, { 0.02, h, 0.02 }, DARK) end
  local g = { 0.4, 1, 0.55 }
  box(o.glow, { 0, h * 0.5, 0 }, { 0.06, 0.006, 0.002 }, g)
  box(o.glow, { 0, h * 0.5, 0 }, { 0.006, 0.06, 0.002 }, g)
  for i = -2, 2 do
    if i ~= 0 then box(o.glow, { 0, h * 0.5 + i * h * 0.16, 0 }, { w * 0.4, 0.004, 0.002 }, g) end
  end
  return o
end

return instruments

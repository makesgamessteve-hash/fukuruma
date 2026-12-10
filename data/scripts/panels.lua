-- The visor's panels (hud-and-help spec): the status (credits, where the Commander is, hunger and rest), the active
-- contract, a minimap (the deck's rooms aboard and the way on; outside, the dolls and contacts round the Commander) and
-- a line of the keys that work now. Presentation only: it reads the simulation, never changes it. I hides the panels.
local chain = require("chain")
local interior = require("interior")
local dolls = require("dolls")
local actions = require("fk.actions")
local ui = require("fk.ui")
local S = require("strings").t

local panels = { W = 140, MAP = 64, shown = true }
local C = ui.COLORS

-- The key an action is on now (its first; rebinding shows), upper case.
function panels.key(name)
  local up = name:sub(-1) == "+" -- ("lift+": an axis's positive key)
  local def = actions.def(up and name:sub(1, -2) or name)
  local k = def and (def.keys or (up and def.positive) or def.negative or {})[1]
  return k and (k:upper():gsub("^LEFT ", "")) or "?"
end

-- The move keys, as one (WASD).
local function move_keys()
  return panels.key("move_y") .. panels.key("move_x") .. panels.key("move_y+") .. panels.key("move_x+")
end

-- The room of a layout that holds (x, z), or nil.
local function room_at(layout, x, z)
  for _, r in ipairs(layout.rooms) do
    if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then return r end
  end
end

-- What the status panel says: {credits, place, hunger, fatigue}.
function panels.status()
  local walk, c = chain.walking(), chain.current()
  local place = dolls.by_id[c.kind].name:upper()
  if walk then
    local layout = chain.walk_layout(walk)
    local r = room_at(layout, walk.x, walk.z)
    place = ((r and r.name) or layout.name or place):upper()
  end
  local life = require("living").state()
  return { credits = require("economy").state().credits or 0, place = place, hunger = life.hunger, fatigue = life.fatigue }
end

-- The active contract, read only (contracts.active() would create its table, and change the state hash with it).
local function active()
  local c = require("story").state().contracts
  return c and c.active
end

-- The contract panel's lines, or nil with none.
function panels.contract()
  local a = active()
  if not a then return nil end
  local what = S("contract." .. a.kind, a.name)
  local tier = a.tier and S("hud.tier", a.tier, S("risk." .. a.tier):upper()) or ""
  return { what, tier .. S("hud.pay", a.pay or 0) .. (a.complete and S("hud.done") or "") }
end

-- The keys worth showing now: {{key, what}, ...}.
function panels.hints()
  local out = {}
  local function add(action, what) out[#out + 1] = { action == "move" and move_keys() or panels.key(action), S("hud.key." .. what) } end
  local walk = chain.walking()
  if walk then
    add("move", "move") add("sprint", "run")
  elseif chain.on_foot() then
    add("move", "move") add("scan", "scan") add("dig", "dig") add("board_up", "board")
  else
    add("move", "steer")
    if chain.autopilot_target() then add("autopilot", "autopilot") end
    if require("warp").allowed() then add("warp", "warp") end
    if chain.down() then add("board_down", "down") end
    if chain.up() then add("board_up", "up") end
  end
  if chain.use_hint() then add("use", "use") end
  add("map", "map") add("help", "help")
  return out
end

local function bar(x, y, label, v, color)
  fk.gfx.text(x, y, label, C.dim)
  fk.gfx.rect(x + 48, y + 2, 64, 4, { 1, 1, 1, 0.15 })
  fk.gfx.rect(x + 48, y + 2, math.floor(64 * math.max(0, math.min(1, v)) + 0.5), 4, v > 0.8 and C.warn or color)
end

local function clip(text, n) return #text > n and text:sub(1, n - 1) .. "." or text end

-- The minimap's marks: {rooms = {{x0, z0, x1, z1}}, dots = {{x, z, color}}, way = {x, z}, scale, yaw} round the
-- Commander at (0, 0), map up their doll's front aboard and north outside.
function panels.map(helmet_yaw)
  local walk = chain.walking()
  if walk then
    local layout = chain.walk_layout(walk)
    local out = { rooms = {}, dots = {}, scale = 0.75, yaw = helmet_yaw }
    for _, r in ipairs(layout.rooms) do
      if r.x1 - walk.x > -60 and r.x0 - walk.x < 60 and r.z1 - walk.z > -60 and r.z0 - walk.z < 60 then
        out.rooms[#out.rooms + 1] = { r.x0 - walk.x, r.z0 - walk.z, r.x1 - walk.x, r.z1 - walk.z }
      end
    end
    local way = require("tram").waypoint(layout, walk, chain.walk_kind(walk), active())
    if way then out.way = { way[1] - walk.x, way[2] - walk.z } end
    return out
  end
  local at = chain.on_foot() and chain.suit() or chain.current()
  local reach = chain.on_foot() and 250 or math.max(500, dolls.by_id[at.kind].size_m * 4)
  local out = { rooms = {}, dots = {}, scale = panels.MAP / 2 / reach, yaw = helmet_yaw + (at.yaw or 0) }
  for _, d in ipairs(chain.state().dolls) do
    if d ~= at and chain.here(d) and d.kind ~= "exosuit" then out.dots[#out.dots + 1] = { d.x - at.x, d.z - at.z, C.accent } end
  end
  for _, c in ipairs(require("sensors").contacts(at.x, at.z)) do
    if not c.stale then out.dots[#out.dots + 1] = { c.x - at.x, c.z - at.z, c.kind == "raiders" and C.danger or C.warn } end
  end
  return out
end

-- Draws the minimap m at (x, y): north (or the doll's front) up, the Commander in the middle, the way on at the edge
-- when it is past it.
local function draw_map(m, x, y)
  local N, k = panels.MAP, m.scale
  ui.panel(x, y, N, N, 0.6)
  local cx, cy = x + N / 2, y + N / 2
  local function px(dx, dz) return cx - dx * k, cy - dz * k end -- (the view's right is -x)
  for _, r in ipairs(m.rooms) do -- (each room's outline, cut to the map)
    local ax, ay = px(r[3], r[4])
    local bx, by = px(r[1], r[2])
    local x0, y0, x1, y1 = math.max(x + 1, ax), math.max(y + 1, ay), math.min(x + N - 1, bx), math.min(y + N - 1, by)
    if x1 > x0 and y1 > y0 then
      fk.gfx.rect(math.floor(x0), math.floor(y0), math.max(1, math.floor(x1 - x0)), math.max(1, math.floor(y1 - y0)), { 0.5, 0.86, 1, 0.12 })
      if ay >= y0 then fk.gfx.rect(math.floor(x0), math.floor(ay), math.floor(x1 - x0), 1, C.dim) end
      if by <= y1 then fk.gfx.rect(math.floor(x0), math.floor(by), math.floor(x1 - x0), 1, C.dim) end
      if ax >= x0 then fk.gfx.rect(math.floor(ax), math.floor(y0), 1, math.floor(y1 - y0), C.dim) end
      if bx <= x1 then fk.gfx.rect(math.floor(bx), math.floor(y0), 1, math.floor(y1 - y0), C.dim) end
    end
  end
  for _, d in ipairs(m.dots) do
    local dx, dy = px(d[1], d[2])
    if dx > x + 1 and dx < x + N - 2 and dy > y + 1 and dy < y + N - 2 then fk.gfx.rect(math.floor(dx) - 1, math.floor(dy) - 1, 2, 2, d[3]) end
  end
  if m.way then -- (the way on: past the edge, at the edge towards it)
    local dx, dy = -m.way[1] * k, -m.way[2] * k
    local far = math.max(math.abs(dx), math.abs(dy)) / (N / 2 - 3)
    if far > 1 then dx, dy = dx / far, dy / far end
    fk.gfx.rect(math.floor(cx + dx) - 2, math.floor(cy + dy) - 2, 4, 4, C.good)
  end
  local s, c = fk.math.sin(m.yaw), fk.math.cos(m.yaw) -- the Commander: a dot and where they look
  fk.gfx.rect(math.floor(cx) - 1, math.floor(cy) - 1, 3, 3, C.text)
  for i = 2, 6 do fk.gfx.rect(math.floor(cx - s * i), math.floor(cy - c * i), 1, 1, C.text) end
end

-- Draws the panels and the key line on a w x h visor; yaw: where the Commander looks.
function panels.draw(w, h, yaw)
  local touch = fk.input.device() == "touch"
  if not touch then -- (touch: its buttons say the same)
    local parts = {}
    for _, k in ipairs(panels.hints()) do parts[#parts + 1] = k[1] .. " " .. k[2] end
    local line = table.concat(parts, "  ")
    fk.gfx.text(math.floor(w / 2 - #line * 4), h - 9, line, C.dim)
  end
  if not panels.shown then return end
  local x, y = w - panels.W - 6, 46 -- (under the journal; on touch at the left under the suit lines, clear of the buttons)
  if touch then x, y = 6, 126 end
  local st = panels.status()
  local con = panels.contract()
  ui.panel(x, y, panels.W, 44)
  fk.gfx.text(x + 4, y + 4, S("hud.credits", st.credits), C.good)
  fk.gfx.text(x + 4, y + 14, clip(st.place, 17), C.text)
  bar(x + 4, y + 24, S("hud.hunger"), st.hunger, C.accent)
  bar(x + 4, y + 33, S("hud.rest"), st.fatigue, C.accent)
  if touch then x = x + panels.W + 4 else y = y + 48 end -- (touch: the contract beside it, above the stick)
  if con then
    ui.panel(x, y, panels.W, 24)
    fk.gfx.text(x + 4, y + 4, clip(con[1], 17), C.accent)
    fk.gfx.text(x + 4, y + 14, clip(con[2], 17), C.dim)
    y = y + 28
  end
  if not touch then draw_map(panels.map(yaw), x + panels.W - panels.MAP, y) end -- (touch: the MAP button)
end

return panels

-- The way between two dolls, seen (story-start spec): no cut from one seat to another. When the Commander changes dolls
-- in a story game (the board and teleport commands, the suit bay), a shuttle's glass cabin carries the view from where
-- they were to where they are now; between two worlds, and in and out of a berth, the doll itself goes, behind a dark
-- screen. The simulation has them there at once: this is presentation, and the controls rest until it is over.
local sim = require("fk.sim")
local chain = require("chain")
local dolls = require("dolls")
local S = require("strings").t

local transit = { SHORTEST = 3, LONGEST = 7, FADE = 0.12, CRUISE = 3 } -- seconds; FADE: the share dimmed at each end

local function name(kind) return dolls.by_id[kind].name:upper() end

local FRAME = { 0.7, 0.72, 0.76 }
transit.CABIN = { -- a glass cabin 3 m across: its frame only, so the way is seen whichever way it goes
  { "box", at = { 1.45, 1.5, 1.45 }, size = { 0.1, 3, 0.1 }, color = FRAME, mirror = true },
  { "box", at = { 1.45, 1.5, -1.45 }, size = { 0.1, 3, 0.1 }, color = FRAME, mirror = true },
}
for _, y in ipairs({ 0, 3 }) do
  transit.CABIN[#transit.CABIN + 1] = { "box", at = { 1.45, y, 0 }, size = { 0.1, 0.1, 3 }, color = FRAME, mirror = true }
  for _, z in ipairs({ -1.45, 1.45 }) do transit.CABIN[#transit.CABIN + 1] = { "box", at = { 0, y, z }, size = { 3, 0.1, 0.1 }, color = FRAME } end
end

-- Listens for what starts a way. state: kept between frames ({eye = the last eye}); now(): presentation time; on():
-- whether ways are shown (a story game, no headset: a view that flies by itself is no comfort in VR).
function transit.listen(state, now, on)
  local function start(e)
    if e.player or not state.eye or not on() then return end -- (a co-pilot's change of dolls is not the Commander's)
    state.pending = { id = e.id, kind = e.kind, from = state.eye, at = now() }
  end
  sim.listen("board", start)
  sim.listen("teleport", start)
  sim.listen("deploy", function(e) start(e) if state.pending then state.pending.deployed = true end end)
  local function cruise(line) state.cruise = { at = now(), line = line } end
  sim.listen("survey", function(e)
    if not e.moved or not on() then return end
    local v = require("universe").view()
    cruise(S("transit.cruise", v.sys.bodies[v.place].name:upper()))
  end)
  sim.listen("dock", function(e) if on() then cruise(S("transit.dock", name(e.kind))) end end)
end

-- Whether a way is under way (the controls rest).
function transit.busy(state) return (state.way or state.pending or state.cruise) ~= nil end

-- The view on the way: the eye, its yaw and pitch, or nil when there is none. eye: where the Commander's eyes are now.
function transit.view(state, eye, now)
  local p = state.pending
  if p then
    state.pending = nil
    if p.id ~= chain.current().id then -- (a doll set out, the Commander not in it: no way)
    elseif p.deployed and p.kind ~= "exosuit" then state.cruise = { at = now, line = S("transit.launch", name(p.kind)) } -- (out of its berth)
    else
      local d = math.sqrt((eye[1] - p.from[1]) ^ 2 + (eye[2] - p.from[2]) ^ 2 + (eye[3] - p.from[3]) ^ 2)
      p.D, p.T = d, math.min(transit.LONGEST, transit.SHORTEST + d / 5000)
      if d > 5 then state.way = p end
    end
  end
  state.eye = eye
  local w = state.way
  if not w then return nil end
  local k = (now - w.at) / w.T
  if k >= 1 then state.way = nil return nil end
  w.k = math.max(0, k)
  local s = w.k * w.k * (3 - 2 * w.k)
  local dx, dy, dz = eye[1] - w.from[1], eye[2] - w.from[2], eye[3] - w.from[3]
  local len = math.max(1, math.sqrt(dx * dx + dy * dy + dz * dz))
  return { w.from[1] + dx * s, w.from[2] + dy * s, w.from[3] + dz * s }, math.atan(dx, dz), math.asin(dy / len) * 0.9
end

-- Over the view: the dark at each end of a way, where to and how far; or the cruise between two worlds.
function transit.overlay(state, w, h, now)
  local line, dark
  if state.way then
    local k = state.way.k or 0
    dark = math.max(1 - k / transit.FADE, 1 - (1 - k) / transit.FADE, 0)
    local left = state.way.D * (1 - k * k * (3 - 2 * k))
    line = S("transit.shuttle", name(state.way.kind), left >= 1000 and string.format("%.0f KM", left / 1000) or string.format("%.0f M", left))
  elseif state.cruise then
    local k = (now - state.cruise.at) / transit.CRUISE
    if k >= 1 then state.cruise = nil return end
    dark, line = math.min(1, (1 - k) * 3), state.cruise.line
  else return end
  if dark > 0 then fk.gfx.rect(0, 0, w, h, { 0, 0, 0, dark }) end
  fk.gfx.text(math.floor(w / 2 - #line * 4), math.floor(h * 0.7), line, require("fk.ui").COLORS.accent)
end

return transit

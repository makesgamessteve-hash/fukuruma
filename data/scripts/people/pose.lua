-- crews spec, people: procedural animation, presentation only. A pose is a few numbers (what someone is doing and
-- the time); pose.bones turns it into the skin matrices fk.gfx.draw takes, from the figure's own joints.
--   pose.rig(joints, bones) -> rig: joints from shape:joints(), bones from human:bones()
--   pose.bones(rig, p) -> {16 numbers per bone}; p = {kind = "stand" | "walk" | "sit" | "type" | "talk", t (seconds),
--   phase (walk: radians of the stride), seat (sit, type: the seat's height, m), look = {yaw, pitch} (radians from
--   straight ahead, yaw towards the figure's left (+x): the head turns, the neck helps)}
local pose = {}

function pose.rig(joints, bones)
  local rig = { rest = {}, parent = {}, index = {}, name = {} }
  for i, b in ipairs(bones) do
    rig.rest[i] = { joints[i * 3 - 2], joints[i * 3 - 1], joints[i * 3] }
    rig.parent[i] = b.parent
    rig.index[b.name], rig.name[i] = i, b.name
  end
  -- the arms hang from the A-pose: each segment's angle off straight down, in the x-y plane
  local function angle(a, b)
    local p, q = rig.rest[rig.index[a]], rig.rest[rig.index[b]]
    return math.atan(math.abs(q[1] - p[1]), p[2] - q[2])
  end
  rig.upper_arm = angle("upperarm.l", "lowerarm.l")
  rig.fore_arm = angle("lowerarm.l", "hand.l")
  return rig
end

-- 3 x 3 rotations, row-major
local function euler(yaw, pitch, roll) -- Ry * Rx * Rz
  local cy, sy, cp, sp, cr, sr = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
  -- Rx * Rz
  local a = { cr, -sr, 0, cp * sr, cp * cr, -sp, sp * sr, sp * cr, cp }
  return { cy * a[1] + sy * a[7], cy * a[2] + sy * a[8], cy * a[3] + sy * a[9],
    a[4], a[5], a[6],
    -sy * a[1] + cy * a[7], -sy * a[2] + cy * a[8], -sy * a[3] + cy * a[9] }
end

local function mul(a, b)
  local r = {}
  for i = 0, 2 do
    for j = 1, 3 do r[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j] end
  end
  return r
end

local function apply(m, v)
  return { m[1] * v[1] + m[2] * v[2] + m[3] * v[3], m[4] * v[1] + m[5] * v[2] + m[6] * v[3], m[7] * v[1] + m[8] * v[2] + m[9] * v[3] }
end

-- The local turns of each bone for a pose: {[bone name] = {yaw, pitch, roll}} and the pelvis's offset.
local function turns(rig, p)
  local t, s = p.t or 0, math.sin
  local r = {}
  local function set(name, yaw, pitch, roll)
    local o = r[name] or { 0, 0, 0 }
    r[name] = { o[1] + (yaw or 0), o[2] + (pitch or 0), o[3] + (roll or 0) }
  end
  local down = rig.upper_arm - 0.1 -- arms hang a little away from the body
  set("upperarm.l", 0, 0, -down)
  set("upperarm.r", 0, 0, down)
  set("lowerarm.l", 0, -0.18, -(rig.fore_arm - rig.upper_arm))
  set("lowerarm.r", 0, -0.18, rig.fore_arm - rig.upper_arm)
  local offset = { 0, 0, 0 }
  local breath = s(t * 1.6) * 0.012
  set("chest", 0, -breath, 0)
  local kind = p.kind or "stand"
  if kind == "stand" or kind == "talk" then
    local sway = s(t * 0.35)
    offset[1] = sway * 0.012
    set("pelvis", 0, 0, sway * 0.02)
    set("spine", 0, 0, -sway * 0.02)
    if kind == "talk" then
      set("head", 0, s(t * 3.1) * 0.05, 0)
      local g = 0.5 + 0.5 * s(t * 1.3)
      set("upperarm.r", 0, -0.35 * g, 0)
      set("lowerarm.r", 0, -0.9 * g - 0.2, 0)
    end
  elseif kind == "walk" then
    local ph = p.phase or t * 6
    local a = s(ph)
    set("upperleg.l", 0, -0.42 * a, 0)
    set("upperleg.r", 0, 0.42 * a, 0)
    set("lowerleg.l", 0, 0.65 * math.max(0, -s(ph - 0.6)), 0)
    set("lowerleg.r", 0, 0.65 * math.max(0, s(ph - 0.6)), 0)
    set("foot.l", 0, -0.2 * a, 0)
    set("foot.r", 0, 0.2 * a, 0)
    set("upperarm.l", 0, 0.32 * a, 0)
    set("upperarm.r", 0, -0.32 * a, 0)
    set("lowerarm.l", 0, -0.25, 0)
    set("lowerarm.r", 0, -0.25, 0)
    set("pelvis", 0.07 * a, 0, 0)
    set("chest", -0.1 * a, 0, 0)
    offset[2] = -0.025 + 0.025 * math.abs(math.cos(ph))
  elseif kind == "sit" or kind == "type" then
    local hip = rig.rest[rig.index["upperleg.l"]][2]
    offset[2] = (p.seat or 0.46) + 0.1 - hip
    offset[3] = -0.05
    set("upperleg.l", 0, -1.5, 0)
    set("upperleg.r", 0, -1.5, 0)
    set("lowerleg.l", 0, 1.45, 0)
    set("lowerleg.r", 0, 1.45, 0)
    set("foot.l", 0, 0.05, 0)
    set("foot.r", 0, 0.05, 0)
    if kind == "type" then
      set("spine", 0, -0.12, 0)
      set("upperarm.l", 0, -0.45, 0.25)
      set("upperarm.r", 0, -0.45, -0.25)
      set("lowerarm.l", 0, -1.0, 0)
      set("lowerarm.r", 0, -1.0, 0)
      set("hand.l", 0, 0.12 * s(t * 9), 0)
      set("hand.r", 0, 0.12 * s(t * 9 + 2), 0)
      set("head", 0, 0.2, 0)
    else
      set("upperarm.l", 0, -0.3, 0)
      set("upperarm.r", 0, -0.3, 0)
      set("lowerarm.l", 0, -0.8, 0)
      set("lowerarm.r", 0, -0.8, 0)
    end
  end
  if p.look then
    local yaw = math.max(-1.3, math.min(1.3, p.look[1] or 0))
    local pitch = math.max(-0.6, math.min(0.6, p.look[2] or 0))
    set("neck", yaw * 0.4, pitch * 0.4, 0)
    set("head", yaw * 0.6, pitch * 0.6, 0)
  end
  return r, offset
end

function pose.bones(rig, p)
  local r, offset = turns(rig, p)
  local G, P, out = {}, {}, {}
  for i = 1, #rig.rest do
    local t = r[rig.name[i]]
    local L = t and euler(t[1], t[2], t[3]) or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
    local parent, rest = rig.parent[i], rig.rest[i]
    if parent == 0 then
      G[i] = L
      P[i] = { rest[1] + offset[1], rest[2] + offset[2], rest[3] + offset[3] }
    else
      G[i] = mul(G[parent], L)
      local pr = rig.rest[parent]
      local d = apply(G[parent], { rest[1] - pr[1], rest[2] - pr[2], rest[3] - pr[3] })
      P[i] = { P[parent][1] + d[1], P[parent][2] + d[2], P[parent][3] + d[3] }
    end
    local g, q = G[i], P[i]
    local gr = apply(g, rest)
    local o = (i - 1) * 16
    out[o + 1], out[o + 2], out[o + 3], out[o + 4] = g[1], g[4], g[7], 0
    out[o + 5], out[o + 6], out[o + 7], out[o + 8] = g[2], g[5], g[8], 0
    out[o + 9], out[o + 10], out[o + 11], out[o + 12] = g[3], g[6], g[9], 0
    out[o + 13], out[o + 14], out[o + 15], out[o + 16] = q[1] - gr[1], q[2] - gr[2], q[3] - gr[3], 1
  end
  return out
end

return pose

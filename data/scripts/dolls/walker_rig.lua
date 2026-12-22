-- The Walker's jointed model (doll-models spec): data/models/walker.glb posed from the doll's own state, so its legs step
-- as far as it walks. Presentation only: the simulation knows nothing of the legs.
local rig = {}

rig.LIFT = 4 -- metres a foot rises in its step
rig.STAND = 3 -- metres the hull rises onto its legs to walk, so that they have room to lift the feet
rig.HIGHEST = 5 -- metres the hull rises at most, when a foot stands higher than its middle too
rig.LOW, rig.HIGH = -6, 1.2 -- metres a foot moves from rest against the hull before the leg's parts would touch: steeper
-- ground, and the foot sinks in or hangs
rig.LEGS = { leg_fr = 0, leg_bl = 0, leg_fl = 0.5, leg_br = 0.5 } -- (diagonal pairs take turns: their phase in the gait)

-- Where a foot is, at phase p (0 to 1) of a gait that covers stride metres: {ahead of its place at rest, up} in metres.
-- For half of it the foot stands (it moves back as fast as the hull moves on), then it swings forward.
function rig.step(p, stride)
  p = p % 1
  local reach = stride / 4
  if p < 0.5 then return reach * (1 - 4 * p), 0 end
  local k = (p - 0.5) * 2
  return reach * (2 * k * k * (3 - 2 * k) - 1), rig.LIFT * math.sin(k * math.pi)
end

-- How a leg's joints turn from rest (radians: hip, thigh, shin, foot) so that its ankle moves by ahead and up metres.
-- at: the rest places of its joints {hip, thigh, shin, foot}, each {x, y, z}.
function rig.solve(at, ahead, up)
  local hip, thigh, shin, foot = at.hip, at.thigh, at.shin, at.foot
  local function flat(a, b) return math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2) end
  local fx, fz = foot[1] - hip[1], foot[3] - hip[3]
  local offset = flat(hip, thigh)
  local a, b = math.sqrt(flat(thigh, shin) ^ 2 + (shin[2] - thigh[2]) ^ 2), math.sqrt(flat(shin, foot) ^ 2 + (foot[2] - shin[2]) ^ 2)
  local r, h = math.sqrt(fx * fx + (fz + ahead) ^ 2) - offset, foot[2] + up - thigh[2]
  local reach = math.min(math.sqrt(r * r + h * h), a + b - 0.01)
  local thigh_up = math.atan(h, r) + math.acos((a * a + reach * reach - b * b) / (2 * a * reach))
  local shin_up = math.atan(h - a * math.sin(thigh_up), r - a * math.cos(thigh_up))
  local thigh_rest, shin_rest = math.atan(shin[2] - thigh[2], flat(thigh, shin)), math.atan(foot[2] - shin[2], flat(shin, foot))
  local yaw = math.atan(fx, fz + ahead) - math.atan(fx, fz)
  yaw = yaw > math.pi and yaw - 2 * math.pi or yaw < -math.pi and yaw + 2 * math.pi or yaw
  local dt, ds = thigh_up - thigh_rest, shin_up - shin_rest
  return yaw, dt, ds - dt, -ds
end

-- The rig of the model at path: its pose and where each leg's joints are at rest.
function rig.new(path)
  local r = { model = fk.gfx.model(path), legs = {} }
  r.pose = fk.anim.pose(r.model)
  for leg in pairs(rig.LEGS) do
    local at = {}
    for _, joint in ipairs({ "hip", "thigh", "shin", "foot" }) do
      local m = r.pose:global(leg .. "." .. joint)
      at[joint] = { m[13], m[14], m[15] }
    end
    r.legs[leg] = at
  end
  return r
end

-- Poses rig r for doll d, which walks with controller ctl over ground(x, z). Returns the pose and how many metres the
-- hull stands above its place at rest. seated: the Commander looks out of its cab, whose own walls
-- (dolls/cockpit.lua) stand in for the model's.
function rig.pose(r, d, ctl, seated, ground)
  local pose, speed = r.pose:rest(), d.speed or 0
  local much = math.min(1, math.abs(speed) / 3) -- (it settles on its feet as it stops)
  local c, s, base = math.cos(d.yaw or 0), math.sin(d.yaw or 0), ground(d.x, d.z)
  local steps, highest = {}, 0
  for leg, phase in pairs(rig.LEGS) do
    local at = r.legs[leg]
    local ahead, up = rig.step((d.stride or 0) / ctl.stride + phase, ctl.stride)
    ahead = ahead * much * (speed < 0 and -1 or 1)
    local fx, fz = at.foot[1], at.foot[3] + ahead
    local rise = ground(d.x + fx * c + fz * s, d.z - fx * s + fz * c) - base -- (each foot stands on the ground under it)
    steps[leg], highest = { ahead, up * much + rise }, math.max(highest, rise)
  end
  local hull = math.min(rig.HIGHEST, rig.STAND * much + highest)
  for leg, step in pairs(steps) do
    local at = r.legs[leg]
    local yaw, thigh, shin, foot = rig.solve(at, step[1], math.max(rig.LOW, math.min(rig.HIGH, step[2] - hull)))
    local x, z = at.foot[1] - at.hip[1], at.foot[3] - at.hip[3]
    local raise = { -z, 0, x } -- (the axis that turns outwards to up)
    pose:rotate(leg .. ".hip", { 0, 1, 0 }, yaw)
    pose:rotate(leg .. ".thigh", raise, thigh)
    pose:rotate(leg .. ".shin", raise, shin)
    pose:rotate(leg .. ".foot", raise, foot)
  end
  if seated then pose:scale("cockpit", 0) end
  return pose, hull
end

return rig

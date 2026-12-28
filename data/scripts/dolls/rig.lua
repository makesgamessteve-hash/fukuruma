-- The dolls' jointed models (doll-models spec): a doll's model (data/models/*.glb, its def.model) posed from the doll's
-- own state: its legs step as far as it walks, its folding parts fold (bone "fold"), and the bridge around the
-- Commander's seat is hidden from it (bone "cockpit"). Presentation only: the simulation knows nothing of it.
-- A legged doll's def.gait, in metres: lift = how far a foot rises in its step; stand = how far the hull rises onto its
-- legs to walk, so that they have room to lift the feet; highest = the most it rises, when a foot stands higher than its
-- middle too; low, high = how far a foot moves from rest against the hull before the leg's parts would touch (steeper
-- ground, and the foot sinks in or hangs); legs = {name = its phase in the gait}; room = {joint = {from, to}} (degrees
-- from rest, checked by the tests).
local rig = {}

-- Where a foot is, at phase p (0 to 1) of a gait that covers stride metres and lifts the feet by lift:
-- {ahead of its place at rest, up} in metres.
-- For half of it the foot stands (it moves back as fast as the hull moves on), then it swings forward.
function rig.step(p, stride, lift)
  p = p % 1
  local reach = stride / 4
  if p < 0.5 then return reach * (1 - 4 * p), 0 end
  local k = (p - 0.5) * 2
  return reach * (2 * k * k * (3 - 2 * k) - 1), lift * math.sin(k * math.pi)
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

-- The rig of doll def's model: its pose and where each leg's joints are at rest.
function rig.new(def)
  local r = { def = def, model = fk.gfx.model(def.model), legs = {} }
  r.pose = fk.anim.pose(r.model)
  r.cockpit, r.fold = r.pose:node("cockpit"), r.pose:node("fold")
  for leg in pairs(def.gait and def.gait.legs or {}) do
    local at = {}
    for _, joint in ipairs({ "hip", "thigh", "shin", "foot" }) do
      local m = r.pose:global(leg .. "." .. joint)
      at[joint] = { m[13], m[14], m[15] }
    end
    r.legs[leg] = at
  end
  return r
end

-- Steps the legs of rig r for doll d over ground(x, z). Returns how many metres the hull stands above its place at rest.
local function walk(r, d, ground)
  local pose, speed, gait, stride = r.pose, d.speed or 0, r.def.gait, r.def.controller.stride
  local much = math.min(1, math.abs(speed) / r.def.controller.speed * 3) -- (it settles on its feet as it stops)
  local c, s, base = math.cos(d.yaw or 0), math.sin(d.yaw or 0), ground(d.x, d.z)
  local steps, highest = {}, 0
  for leg, phase in pairs(gait.legs) do
    local at = r.legs[leg]
    local ahead, up = rig.step((d.stride or 0) / stride + phase, stride, gait.lift)
    ahead = ahead * much * (speed < 0 and -1 or 1)
    local fx, fz = at.foot[1], at.foot[3] + ahead
    local rise = ground(d.x + fx * c + fz * s, d.z - fx * s + fz * c) - base -- (each foot stands on the ground under it)
    steps[leg], highest = { ahead, up * much + rise }, math.max(highest, rise)
  end
  local hull = math.min(gait.highest, gait.stand * much + highest)
  for leg, step in pairs(steps) do
    local at = r.legs[leg]
    local yaw, thigh, shin, foot = rig.solve(at, step[1], math.max(gait.low, math.min(gait.high, step[2] - hull)))
    local x, z = at.foot[1] - at.hip[1], at.foot[3] - at.hip[3]
    local raise = { -z, 0, x } -- (the axis that turns outwards to up)
    pose:rotate(leg .. ".hip", { 0, 1, 0 }, yaw)
    pose:rotate(leg .. ".thigh", raise, thigh)
    pose:rotate(leg .. ".shin", raise, shin)
    pose:rotate(leg .. ".foot", raise, foot)
  end
  return hull
end

-- Poses rig r for doll d over ground(x, z). Returns the pose and how many metres the hull stands above its place at
-- rest. seated: the Commander looks out of its bridge, whose own walls (dolls/cockpit.lua) stand in for the model's.
-- open: how far its folding parts are out (1: all the way; they fold towards the y axis). lid: how far its lid is up (0 to 1).
function rig.pose(r, d, seated, ground, open, lid)
  r.pose:rest()
  if r.def.lid and lid then r.pose:sample("open", lid) end
  local hull = r.def.gait and walk(r, d, ground) or 0
  if r.fold and open then r.pose:scale("fold", open, 1, open) end
  if r.cockpit and seated then r.pose:scale("cockpit", 0) end
  return r.pose, hull
end

-- The model of doll def as it rides docked, folded where it folds: {model, pose}. far: its plainer model, where it has one.
function rig.stowed(def, far)
  local model = fk.gfx.model(far and def.far_model or def.model)
  local pose = fk.anim.pose(model)
  if def.folded then pose:scale("fold", def.folded, 1, def.folded) end
  return { model = model, pose = pose }
end

return rig

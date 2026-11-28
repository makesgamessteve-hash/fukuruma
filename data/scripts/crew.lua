-- Harbour's crews (story-start spec): suited, helmeted figures walking its concourse and corridor. The Exosuit's
-- model at human size, in a handful of liveries, each going to and fro along a lane at a walk. Presentation only:
-- nothing to bump into or talk to, the same every time (their lanes follow from their number and the time).
local anim = require("fk.anim")

local crew = { COUNT = 16, SPEED = 1.3, SCALE = 0.5 } -- (the suit's walk clip is made for 2.6 m/s at full size)
local LIVERIES = { { 0.9, 0.55, 0.25 }, { 0.35, 0.6, 0.85 }, { 0.85, 0.85, 0.82 }, { 0.5, 0.75, 0.4 }, { 0.8, 0.35, 0.3 }, { 0.6, 0.5, 0.8 } }
local POSES = 3 -- walkers share a few poses, a step apart

-- The lanes of a layout with a concourse: {x0, z0, x1, z1} each, clear of the benches, columns and stalls.
function crew.lanes(layout)
  local hall
  for _, r in ipairs(layout.rooms) do if r.name == "concourse" then hall = r end end
  if not hall then return {} end
  local z0, z1 = hall.z0, hall.z1
  local lanes = { { -0.7, 3, -0.7, z0 + 2 }, { 0.7, z0 + 2, 0.7, 3 } } -- up and down the corridor
  for _, x in ipairs({ -4.2, -2.6, 2.6, 4.2 }) do lanes[#lanes + 1] = { x, z0 + 2, x, z1 - 6 } end -- along the hall
  for _, z in ipairs({ z0 + 3.5, z1 - 6.5 }) do lanes[#lanes + 1] = { -10.5, z, 10.5, z } end -- across it, between the columns
  return lanes
end

-- Where figure i is on its lane at time t: x, z and the way it faces (radians).
function crew.at(lanes, i, t)
  local lane = lanes[(i - 1) % #lanes + 1]
  local dx, dz = lane[3] - lane[1], lane[4] - lane[2]
  local len = math.sqrt(dx * dx + dz * dz)
  local s = (t * crew.SPEED * (0.85 + (i * 37 % 10) * 0.03) + i * 7.3) % (2 * len) -- there and back
  local back = s > len
  if back then s = 2 * len - s end
  return lane[1] + dx * s / len, lane[2] + dz * s / len, math.atan(back and -dx or dx, back and -dz or dz)
end

-- Draws the crews of a layout with a concourse. state: {machines, poses} kept between frames; model: the Exosuit's;
-- place(x, y, z) -> the point in the world; yaw: the doll's.
function crew.draw(state, model, layout, place, yaw, t, dt)
  local lanes = crew.lanes(layout)
  if #lanes == 0 then return 0 end
  if not state.poses then
    state.poses, state.machines = {}, {}
    for k = 1, POSES do
      local walk = anim.blend1d(model, { { clip = "walk", at = 2.6 } }, "speed")
      state.machines[k] = anim.machine({ model = model, start = "move", states = { move = { tree = walk } } })
      state.poses[k] = fk.anim.pose(model)
      state.machines[k]:update(k * 0.37, { speed = 2.6 }) -- (a step apart)
    end
  end
  for k = 1, POSES do
    state.machines[k]:update(dt, { speed = 2.6 })
    state.machines[k]:apply(state.poses[k])
  end
  for i = 1, crew.COUNT do
    local x, z, facing = crew.at(lanes, i, t)
    local p = place(x, 0, z)
    local a, s = facing + yaw, crew.SCALE
    local c, sn = math.cos(a) * s, math.sin(a) * s
    fk.gfx.draw(model, { c, 0, -sn, 0, 0, s, 0, 0, sn, 0, c, 0, p[1], p[2], p[3], 1 },
      { pose = state.poses[(i - 1) % POSES + 1], color = LIVERIES[(i - 1) % #LIVERIES + 1], indoor = true })
  end
  return crew.COUNT
end

return crew

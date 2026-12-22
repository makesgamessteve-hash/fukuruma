-- dolls/walker_rig.lua (doll-models spec): the Walker's legs step as far as it walks, inside their joints' limits.
local dolls = require("dolls")
local rig = require("dolls.walker_rig")

local function flat() return 0 end

-- Where a bone is in the world for a doll walking along +z from z.
local function place(pose, hull, bone, d)
  local m = pose:global(bone)
  return m[13] + (d.x or 0), m[14] + hull, m[15] + (d.z or 0)
end

return {
  ["at rest the model stands as it was built, on the feet that bodies bump into"] = function()
    local def = dolls.by_id.walker
    local r = rig.new(def.model)
    local pose, hull = rig.pose(r, { x = 0, z = 0 }, def.controller, false, flat)
    for i, leg in ipairs({ "leg_fl", "leg_fr", "leg_bl", "leg_br" }) do
      local x, y, z = place(pose, hull, leg .. ".foot", {})
      local at = r.legs[leg].foot
      assert(math.abs(x - at[1]) + math.abs(y - at[2]) + math.abs(z - at[3]) < 0.02, leg)
      local found
      for _, f in ipairs(def.feet) do found = found or math.abs(f[1] - x) + math.abs(f[2] - z) < 0.1 end
      assert(found, leg .. " has its collider")
    end
  end,
  ["a standing foot stays where it is while the Walker walks on"] = function()
    local def = dolls.by_id.walker
    local r = rig.new(def.model)
    for leg, phase in pairs(rig.LEGS) do
      local first
      for k = 0, 10 do
        local s = ((0.02 + 0.046 * k) - phase) % 1 * def.controller.stride
        local walked = (0.02 + 0.046 * k) * def.controller.stride
        local pose, hull = rig.pose(r, { x = 0, z = walked, stride = s, speed = 9 }, def.controller, false, flat)
        local x, y, z = place(pose, hull, leg .. ".foot", { z = walked })
        first = first or { x, z }
        assert(math.abs(x - first[1]) < 0.05 and math.abs(z - first[2]) < 0.05 and math.abs(y - 2.8) < 0.05, leg .. " slides")
      end
    end
  end,
  ["the joints keep to the model's limits, and the feet lift"] = function()
    local def = dolls.by_id.walker
    local r = rig.new(def.model)
    local highest = 0
    for _, ground in ipairs({ -8, 0, 8 }) do
      for k = 0, 50 do
        local ahead, up = rig.step(k / 50, def.controller.stride)
        highest = math.max(highest, up)
        for leg, at in pairs(r.legs) do
          local yaw, thigh, shin, foot = rig.solve(at, ahead, math.max(rig.LOW, math.min(rig.HIGH, up + ground)))
          local function within(a, rest, low, high) -- (degrees; the CAD's angles turn the other way)
            local v = rest - math.deg(a)
            assert(v > low and v < high, ("%s at %.2f on %g m: %.1f"):format(leg, k / 50, ground, v))
          end
          assert(math.abs(math.deg(yaw)) < 20)
          within(thigh, -45, -65, -10)
          within(shin, 38.99, 0, 52)
          within(foot, 6.01, -14, 26)
        end
      end
    end
    assert(highest > rig.LIFT * 0.95)
  end,
  ["on a slope every foot stands on the ground under it"] = function()
    local def = dolls.by_id.walker
    local r = rig.new(def.model)
    local function slope(_, z) return z * 0.1 end
    local pose, hull = rig.pose(r, { x = 0, z = 0 }, def.controller, false, slope)
    for leg in pairs(rig.LEGS) do
      local x, y, z = place(pose, hull, leg .. ".foot", {})
      assert(math.abs(y - 2.8 - slope(x, z)) < 0.05, leg)
    end
  end,
  ["it walks backwards too, and its cab is hidden from its own seat"] = function()
    local def = dolls.by_id.walker
    local r = rig.new(def.model)
    local foot = function(speed)
      local pose, hull = rig.pose(r, { x = 0, z = 0, stride = 1, speed = speed }, def.controller, false, flat)
      return select(3, place(pose, hull, "leg_fr.foot", {}))
    end
    assert(foot(9) > r.legs.leg_fr.foot[3] + 3 and foot(-9) < r.legs.leg_fr.foot[3] - 3)
    local pose = rig.pose(r, { x = 0, z = 0 }, def.controller, true, flat)
    assert(math.abs(pose:global("cockpit")[1]) < 1e-6)
  end,
}

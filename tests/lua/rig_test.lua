-- dolls/rig.lua (doll-models spec): every doll's model has the size its data says; the legs step as far as the doll
-- walks, inside the room their joints have; bridges hide from their own seat; what folds, folds.
local dolls = require("dolls")
local rig = require("dolls.rig")

local function flat() return 0 end

-- Where a bone is in the world for a doll walking along +z from z.
local function place(pose, hull, bone, d)
  local m = pose:global(bone)
  return m[13] + (d.x or 0), m[14] + hull, m[15] + (d.z or 0)
end

local function legged(check)
  for _, kind in ipairs({ "walker", "land_explorer" }) do
    local def = dolls.by_id[kind]
    check(def, rig.new(def), def.size_m, kind)
  end
end

return {
  ["at rest a model stands as it was built, on the feet that bodies bump into"] = function()
    legged(function(def, r, size, kind)
      local pose, hull = rig.pose(r, { x = 0, z = 0 }, false, flat)
      for leg in pairs(def.gait.legs) do
        local x, y, z = place(pose, hull, leg .. ".foot", {})
        local at = r.legs[leg].foot
        assert(math.abs(x - at[1]) + math.abs(y - at[2]) + math.abs(z - at[3]) < size * 3e-4, kind .. " " .. leg)
        local found
        for _, f in ipairs(def.feet) do found = found or math.abs(f[1] - x) + math.abs(f[2] - z) < size * 2e-3 end
        assert(found, kind .. ": " .. leg .. " has its collider")
      end
    end)
  end,
  ["a standing foot stays where it is while the doll walks on"] = function()
    legged(function(def, r, size, kind)
      local c = def.controller
      for leg, phase in pairs(def.gait.legs) do
        local first
        for k = 0, 10 do
          local s = ((0.02 + 0.046 * k) - phase) % 1 * c.stride
          local walked = (0.02 + 0.046 * k) * c.stride
          local pose, hull = rig.pose(r, { x = 0, z = walked, stride = s, speed = c.speed }, false, flat)
          local x, y, z = place(pose, hull, leg .. ".foot", { z = walked })
          first = first or { x, z }
          local slip = math.max(math.abs(x - first[1]), math.abs(z - first[2]), math.abs(y - r.legs[leg].foot[2]))
          assert(slip < size * 7e-4, ("%s: %s slides %.2f m"):format(kind, leg, slip))
        end
      end
    end)
  end,
  ["the feet lift, and the joints keep to the room the model has"] = function()
    legged(function(def, r, _, kind)
      local g, highest = def.gait, 0
      for _, ground in ipairs({ g.low, 0, -g.low }) do
        for k = 0, 50 do
          local ahead, up = rig.step(k / 50, def.controller.stride, g.lift)
          highest = math.max(highest, up)
          for leg, at in pairs(r.legs) do
            local turns = { rig.solve(at, ahead, math.max(g.low, math.min(g.high, up + ground))) }
            for j, joint in ipairs({ "hip", "thigh", "shin", "foot" }) do
              local a = math.deg(turns[j])
              assert(a >= g.room[joint][1] and a <= g.room[joint][2], ("%s: %s.%s at %.2f on %g m: %.1f"):format(kind, leg, joint, k / 50, ground, a))
            end
          end
        end
      end
      assert(highest > g.lift * 0.95)
    end)
  end,
  ["on a slope every foot stands on the ground under it"] = function()
    legged(function(def, r, size, kind)
      local function slope(_, z) return z * 0.05 end
      local pose, hull = rig.pose(r, { x = 0, z = 0 }, false, slope)
      for leg in pairs(def.gait.legs) do
        local x, y, z = place(pose, hull, leg .. ".foot", {})
        assert(math.abs(y - r.legs[leg].foot[2] - slope(x, z)) < size * 7e-4, kind .. " " .. leg)
      end
    end)
  end,
  ["it walks backwards too"] = function()
    legged(function(def, r, _, kind)
      local leg = next(def.gait.legs)
      local function foot(speed)
        local pose, hull = rig.pose(r, { x = 0, z = 0, stride = (1 - def.gait.legs[leg]) * def.controller.stride, speed = speed }, false, flat)
        return select(3, place(pose, hull, leg .. ".foot", {})) - r.legs[leg].foot[3]
      end
      local far = def.controller.stride * 0.2
      assert(foot(def.controller.speed) > far and foot(-def.controller.speed) < -far, kind)
    end)
  end,
  ["every doll has its model, whose bridge is hidden from its own seat"] = function()
    for _, def in ipairs(dolls.list) do
      if def.id ~= "exosuit" then
        assert(def.model, def.id)
        local r = rig.new(def)
        assert(r.cockpit or def.id == "harbour", def.id .. " has a cockpit bone")
        if r.cockpit then
          assert(math.abs(rig.pose(r, { x = 0, z = 0 }, true, flat):global("cockpit")[1]) < 1e-6, def.id)
          assert(math.abs(rig.pose(r, { x = 0, z = 0 }, false, flat):global("cockpit")[1]) > 0.5, def.id)
        end
      end
    end
  end,
  ["the station folds towards its axis, half way out and in its rack"] = function()
    local def = dolls.by_id.space_station
    local m = rig.pose(rig.new(def), { x = 0, z = 0 }, false, flat, 0.8):global("fold")
    assert(math.abs(m[1] - 0.8) < 1e-5 and math.abs(m[6] - 1) < 1e-5 and math.abs(m[11] - 0.8) < 1e-5)
    local near, far = rig.stowed(def), rig.stowed(def, true)
    assert(near.model ~= far.model, "twenty in a rack are plainer")
    assert(math.abs(far.pose:global("fold")[1] - def.folded) < 1e-5)
    assert(rig.stowed(dolls.by_id.drop_ship, true).model, "no plainer model: its own")
  end,
  ["the Drop Ship's lid lifts high enough for its cargo to leave under it"] = function()
    local def = dolls.by_id.drop_ship
    local r = rig.new(def)
    local function lid(k) return rig.pose(r, {}, false, flat, 1, k):global("lid")[14] end
    local shut, open = lid(0), lid(1)
    assert(math.abs(shut - 4884) < 5, "shut on the belt: " .. shut)
    local top = def.lid.over + 3451 -- (the Continental Explorer's mast over its own origin)
    assert(open - 10 > top, "open: " .. open .. " over " .. top)
    assert(def.lid.over - 2138 > 7033, "and its keel is over the engines' tops")
    assert(math.abs(lid(0.5) - (shut + open) / 2) < 1)
  end,
}

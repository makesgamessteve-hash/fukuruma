-- The look and feel of each kind of world (rendering and game-feel specs: "each world has its own mood"), by planet
-- class: a colour grade, and motes drifting in the air around the Commander on foot (dust on deserts, snow glitter on
-- ice, embers over lava, pollen on living worlds). Presentation only; data, so mods may add classes.
local archetypes = {}

local DUST = { color = { 0.85, 0.7, 0.45 }, size = 0.04, rise = 0.1, drift = 1.5, count = 3, glow = false }
archetypes.CLASSES = {
  terran = { grade = { contrast = 1.1, saturation = 1.1 }, motes = { color = { 0.9, 0.95, 0.6 }, size = 0.03, rise = 0.2, drift = 0.5, count = 2 } },
  ocean = { grade = { contrast = 1.05, saturation = 1.1, tint = { 0.95, 1, 1.05 } }, motes = { color = { 0.8, 0.9, 1 }, size = 0.03, rise = 0.3, drift = 0.8, count = 2 } },
  super_earth = { grade = { contrast = 1.15, saturation = 1.05, tint = { 1, 1.02, 0.95 } }, motes = { color = { 0.85, 0.9, 0.55 }, size = 0.03, rise = 0.1, drift = 0.4, count = 2 } },
  eyeball = { grade = { contrast = 1.2, saturation = 0.95, tint = { 1.02, 0.99, 0.97 } }, motes = { color = { 1, 0.85, 0.6 }, size = 0.02, rise = 0.1, drift = 0.6, count = 1, glow = true } },
  desert = { grade = { contrast = 1.1, saturation = 1.05, tint = { 1.03, 1, 0.96 } }, motes = DUST },
  lava = { grade = { contrast = 1.2, saturation = 1.15, tint = { 1.05, 0.97, 0.92 } }, motes = { color = { 1, 0.45, 0.1 }, size = 0.05, rise = 1.5, drift = 0.6, count = 4, glow = true } },
  ice = { grade = { contrast = 1.05, saturation = 0.9, tint = { 0.94, 0.98, 1.08 } }, motes = { color = { 0.95, 0.98, 1 }, size = 0.03, rise = -0.4, drift = 0.8, count = 3, glow = true } },
  glacier = { grade = { contrast = 1.05, saturation = 0.85, tint = { 0.92, 0.98, 1.1 } }, motes = { color = { 0.95, 0.98, 1 }, size = 0.03, rise = -0.5, drift = 1, count = 3, glow = true } },
}
archetypes.DEFAULT = { grade = { contrast = 1.1, saturation = 1.1 }, motes = { color = { 0.6, 0.58, 0.55 }, size = 0.03, rise = 0, drift = 0.4, count = 1 } }

-- The archetype of a world class.
function archetypes.of(class) return archetypes.CLASSES[class or ""] or archetypes.DEFAULT end

-- The colour grade for the frame (presentation): the stage's own, shaped by the world's class.
function archetypes.grade(class)
  local a = archetypes.of(class).grade
  fk.gfx.grade({ exposure = -0.6, contrast = a.contrast, saturation = a.saturation, tint = a.tint })
end

-- Motes around the eye (on foot, outside), carried by the wind.
function archetypes.motes(class, eye, wind)
  local m = archetypes.of(class).motes
  if not m or m.count <= 0 then return 0 end
  local w = wind or { 0.8, 0.35 }
  local d = { w[1] * m.drift, m.rise, w[2] * m.drift }
  local l = math.max(math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3]), 1e-3) -- (emit takes a unit direction; the length goes into the speed)
  fk.gfx.emit({ count = m.count, position = { eye[1] + w[1] * 3, eye[2] + 0.5, eye[3] + w[2] * 3 }, radius = 6,
    direction = { d[1] / l, d[2] / l, d[3] / l }, spread = 0.6, speed_min = 0.3 * l, speed_max = l, life_min = 2, life_max = 4,
    size = m.size, size_end = m.size, color = m.color, intensity = m.glow and 4 or nil, alpha = 0.8, alpha_end = 0, glow = m.glow })
  return m.count
end

return archetypes

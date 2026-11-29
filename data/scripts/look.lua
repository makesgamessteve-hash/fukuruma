-- The look's palette roles (visual-style spec; docs/visual-style/03-style-guide.md): the world's colours in one place.
-- Presentation only: colours stored in the simulation keep their values; the code that builds a mesh lifts them here.
local look = {}

look.HULL, look.PANEL, look.TRIM, look.GLASS = { 0.9, 0.91, 0.93 }, { 0.72, 0.75, 0.8 }, { 0.42, 0.44, 0.48 }, { 0.2, 0.32, 0.4 }
look.STONE, look.STONE_DARK = { 0.72, 0.7, 0.66 }, { 0.56, 0.55, 0.53 } -- ruins, pylons, the guardian
look.HOSTILE = { 0.46, 0.44, 0.5 } -- rivals' and thieves' gunmetal, accented with DANGER
look.DANGER = { 1, 0.2, 0.12 } -- danger only: predators' eyes, the guardian, boarders, alarms
look.GLYPH = { 0.3, 0.9, 1 } -- the Makers' light
look.FIRE = { 1, 0.55, 0.25 } -- fires, flares, camp light
look.FLOOR = 0.3 -- the darkest any channel of a surface may be, once lifted

-- c lifted towards white so no channel sits below floor (default look.FLOOR); the hue stays.
function look.lift(c, floor)
  floor = floor or look.FLOOR
  return { floor + c[1] * (1 - floor), floor + c[2] * (1 - floor), floor + c[3] * (1 - floor) }
end

return look

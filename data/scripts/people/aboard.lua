-- crews spec: the crews drawn where they are (presentation: reads the rosters, changes nothing).
--   aboard.bridge(cache, d, c, eye, yaw, now, viewer) draws doll d's officers at their stations on its bridge, seated
--   and typing: c is the built cockpit (its stations, in metres around the eye), eye and yaw the cockpit's frame,
--   viewer the camera's point (for the level of detail). cache keeps the officers' looks and figures between frames.
local crews = require("crews")
local look = require("people.look")
local figure = require("people.figure")
local mat4 = require("mat4")
local cockpit = require("dolls.cockpit")

local aboard = {}
aboard.BUILDS = 2 -- new figures made a frame at most (each takes about 10 ms)

-- The uniform's colour from the doll's livery (interior/style.lua: 0..1): one of four working colours.
local function livery(d)
  local st = require("dolls").by_id[d.kind].style
  return math.floor((st and st.livery or 0) * 4) % 4 + 1
end

-- The look and dress of person p (an officer, or anyone from crews.person), kept in cache by their id.
function aboard.person(cache, d, p)
  local e = cache[p.id]
  if not e then
    local l = look.describe(p.look.seed, p.look.opts)
    e = { look = l, dress = look.uniform(p.dept or "ops", livery(d), { child = p.child, seed = p.look.seed }) }
    cache[p.id] = e
  end
  return e
end

function aboard.bridge(cache, d, c, eye, yaw, now, viewer)
  if not (d and c and c.stations and #c.stations > 0) then return 0 end
  local cy, sy = math.cos(yaw or 0), math.sin(yaw or 0)
  local m = { cy, 0, -sy, 0, 0, 1, 0, 0, sy, 0, cy, 0, eye[1], eye[2], eye[3], 1 }
  local built, drawn = 0, 0
  for k, o in ipairs(crews.officers(d)) do
    local st = c.stations[k]
    local e = st and aboard.person(cache, d, o)
    if e and not e.fig and built < aboard.BUILDS then
      e.fig, built = figure.get(e.look, e.dress), built + 1
    end
    if e and e.fig then
      local place = mat4.multiply(m, mat4.multiply(mat4.translation(st[1], -cockpit.EYE, st[2]), mat4.rotation_y(st[3])))
      local dx, dy, dz = place[13] - viewer[1], place[14] - viewer[2], place[15] - viewer[3]
      figure.draw(e.fig, place, { kind = "type", t = now + k * 1.7, seat = 0.45 }, math.sqrt(dx * dx + dy * dy + dz * dz), { slice = "local" })
      drawn = drawn + 1
    end
  end
  return drawn
end

return aboard

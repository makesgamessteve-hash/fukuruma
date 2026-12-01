-- crews spec, people: a look made flesh. The MakeHuman CC0 figure (data/people/human.bin) morphed by the look's
-- sex, age, ancestry, build and a face of its own; drawn in two meshes (the body: skin, eyes, brows, hair, beard;
-- the clothes) plus small hull parts for a bun, glasses and a headset, skinned on the figure's 17 bones.
--   figure.get(look, dress) -> fig (cached for as long as the look table lives)
--   figure.draw(fig, matrix, p, distance) draws it posed (people.pose's p) at a level of detail for the distance
--   figure.portrait(fig) -> {size, rows = {{x, w, {r, g, b}}, ...} per row}: 48 x 48, 32 colours, rendered once
--   figure.draw_portrait(portrait, x, y) draws it with HUD rectangles
local hull = require("dolls.hull")
local pose = require("people.pose")

local figure = {}
figure.LODS = { 4, 12 } -- metres: the full face within 4 m, a reduced figure to 12 m, a coarse one beyond
figure.PORTRAIT = { size = 48, colors = 32 }

local human
function figure.human()
  human = human or fk.human.load("people/human.bin")
  return human
end

local FACE_DIRS = { "head", "nose", "mouth", "eyes", "chin", "cheek", "eyebrows", "ears", "forehead", "neck" }
local faces
local function face_targets()
  if not faces then
    faces = {}
    for _, name in ipairs(figure.human():targets()) do
      local dir = name:match("^(%a+)/")
      if dir then
        faces[dir] = faces[dir] or {}
        faces[dir][#faces[dir] + 1] = name
      end
    end
  end
  return faces
end

local function tri(x) -- 0..1 -> shares of min, average and max
  return { min = math.max(0, 1 - 2 * x), average = 1 - math.abs(2 * x - 1), max = math.max(0, 2 * x - 1) }
end

-- The morph weights of a look: MakeHuman's macros (sex, age, ancestry, muscle, weight) and some face targets.
function figure.weights(l)
  local w = {}
  local function add(name, x) if x > 0 then w[name] = (w[name] or 0) + x end end
  local sex = l.sex == "m" and "male" or "female"
  local ages
  if l.age <= 11 then ages = { child = 1 }
  elseif l.age < 25 then ages = { child = (25 - l.age) / 14, young = (l.age - 11) / 14 }
  else
    local old = math.min(1, (l.age - 25) / 65)
    ages = { young = 1 - old, old = old }
  end
  for _, e in ipairs({ "african", "asian", "caucasian" }) do
    for a, aw in pairs(ages) do add(e .. "-" .. sex .. "-" .. a, (l.ancestry[e] or 0) * aw) end
  end
  for a, aw in pairs(ages) do
    for m, mw in pairs(tri(l.muscle)) do
      for k, kw in pairs(tri(l.weight)) do add("universal-" .. sex .. "-" .. a .. "-" .. m .. "muscle-" .. k .. "weight", aw * mw * kw) end
    end
  end
  local rng, f = fk.rng("face", l.face), face_targets()
  for _ = 1, 26 do
    local list = f[FACE_DIRS[rng:range(1, #FACE_DIRS)]]
    add(list[rng:range(1, #list)], 0.1 + rng:float() * 0.45)
  end
  return w
end

local HAIR_OFFSET = { crop = 0.004, short = 0.01, bun = 0.012, bob = 0.018 }

local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end

-- The parts of the body mesh and of the clothes, with their paint.
local function parts(l, dress, lod)
  local lips = { l.skin[1] * 0.8 + 0.06, l.skin[2] * 0.5, l.skin[3] * 0.5 }
  local body = { { "skin", { colors = { l.skin, lips }, blend = true } } }
  if lod < 3 then
    body[#body + 1] = { "eyes", { colors = { { 0.86, 0.85, 0.82 }, l.iris, { 0.02, 0.02, 0.02 } } } }
    body[#body + 1] = { "brows", { colors = { l.brow_color }, offset = 0.0015 } }
  end
  if l.hair ~= "bald" then body[#body + 1] = { "hair_" .. l.hair, { colors = { l.hair_color }, offset = HAIR_OFFSET[l.hair] } } end
  if l.beard then body[#body + 1] = { "beard", { colors = { mix(l.hair_color, l.brow_color, 0.5) }, offset = 0.003 } } end
  local suit = { colors = { dress.cloth, dress.shoes, dress.trim, dress.belt, dress.trim } }
  local clothes = { { "suit", suit } }
  if dress.sleeves ~= "rolled" then clothes[2] = { "sleeves", suit } end
  return body, clothes
end

-- Small hull parts: a bun, glasses, a headset on the head bone, the collar on the chest (figure space). Offsets are from the
-- head joint of a 1.77 m figure, measured on the base mesh: the eyes 0.033 up, 0.033 aside, 0.115 forward; the crown
-- 0.161 up; the head 0.093 wide each side and 0.059 back.
local function extras(fig)
  local l, rig = fig.look, fig.rig
  local h = rig.rest[rig.index.head]
  local s = l.height / 1.77
  local p = {}
  local function at(x, y, z) return { h[1] + x * s, h[2] + y * s, h[3] + z * s } end
  if l.hair == "bun" then p[#p + 1] = { "ball", at = at(0, 0.1, -0.085), r = 0.042 * s, sides = 8, color = l.hair_color } end
  if l.glasses then
    local frame = { 0.08, 0.07, 0.065 }
    for _, x in ipairs({ -1, 1 }) do
      p[#p + 1] = { "torus", at = at(0.034 * x, 0.034, 0.135), axis = "z", r = 0.018 * s, tube = 0.0022 * s, sides = 4, segments = 10, color = frame }
      p[#p + 1] = { "strut", from = at(0.052 * x, 0.036, 0.13), to = at(0.09 * x, 0.034, 0.03), size = { 0.003 * s, 0.003 * s }, color = frame }
    end
    p[#p + 1] = { "box", at = at(0, 0.037, 0.143), size = { 0.03 * s, 0.003 * s, 0.003 * s }, color = frame }
  end
  if l.headset then
    local dark = { 0.07, 0.07, 0.08 }
    p[#p + 1] = { "torus", at = at(0, 0.07, -0.005), axis = "z", r = 0.097 * s, tube = 0.006 * s, sides = 6, segments = 14, color = dark }
    p[#p + 1] = { "box", at = at(0.097, 0.03, 0.0), size = { 0.02 * s, 0.05 * s, 0.045 * s }, color = dark }
    p[#p + 1] = { "strut", from = at(0.1, 0.015, 0.02), to = at(0.04, -0.025, 0.125), size = { 0.006 * s, 0.006 * s }, color = dark }
  end
  local m = { positions = {}, colors = {}, indices = {}, joints = {} }
  local function merge(list, bone)
    if #list == 0 then return end
    local part, base = hull.build(list, 1), #m.positions // 3
    for i = 1, #part.positions do m.positions[#m.positions + 1], m.colors[#m.colors + 1] = part.positions[i], part.colors[i] end
    for i = 1, #part.indices do m.indices[#m.indices + 1] = base + part.indices[i] end
    for _ = 1, #part.positions // 3 do m.joints[#m.joints + 1] = bone end
  end
  merge(p, rig.index.head)
  -- the collar in the department's colour, round the neck where the suit ends
  local n = rig.rest[rig.index.neck]
  if fig.dress.collar ~= false then
    merge({ { "torus", at = { n[1], n[2] - 0.005 * s, n[3] + 0.012 * s }, axis = "y", r = 0.074 * s, tube = 0.011 * s, sides = 6,
      segments = 16, color = fig.dress.trim } }, rig.index.chest)
  end
  return #m.positions > 0 and m or nil
end

local cache = setmetatable({}, { __mode = "k" })

function figure.get(l, dress)
  local fig = cache[l]
  if fig and fig.dress == dress then return fig end
  local h = figure.human()
  local shape = h:shape(figure.weights(l), l.height)
  fig = { look = l, dress = dress, shape = shape, rig = pose.rig(shape:joints(), h:bones()), meshes = {} }
  local x = extras(fig)
  fig.extra_table = x
  fig.extra = x and fk.gfx.mesh(x)
  cache[l] = fig
  return fig
end

function figure.lod(distance)
  if distance < figure.LODS[1] then return 1 end
  return distance < figure.LODS[2] and 2 or 3
end

function figure.meshes(fig, lod)
  local m = fig.meshes[lod]
  if not m then
    local body, clothes = parts(fig.look, fig.dress, lod)
    m = { body = fig.shape:mesh(lod, body), clothes = fig.shape:mesh(lod, clothes) }
    fig.meshes[lod] = m
  end
  return m
end

function figure.draw(fig, matrix, p, distance, opts)
  local m = figure.meshes(fig, figure.lod(distance or 0))
  local bones = pose.bones(fig.rig, p or {})
  local o = { roughness = 0.55, bones = bones, slice = opts and opts.slice }
  fk.gfx.draw(m.body, matrix, o)
  fk.gfx.draw(m.clothes, matrix, { roughness = 0.85, bones = bones, slice = o.slice })
  if fig.extra then fk.gfx.draw(fig.extra, matrix, { roughness = 0.4, bones = bones, slice = o.slice }) end
end

-- The portrait: head and shoulders under a warm key light against a dark warm backdrop (owner's style C).
function figure.portrait(fig)
  if fig.portrait then return fig.portrait end
  local l, rig = fig.look, fig.rig
  local head = rig.rest[rig.index.head]
  local body, clothes = parts(l, fig.dress, 1)
  for _, c in ipairs(clothes) do body[#body + 1] = c end
  local s, y = l.height / 1.77, head[2] + 0.05 * l.height / 1.77
  local px = fig.shape:portrait(body, {
    eye = { 0.12 * s, y + 0.03 * s, 1.25 * s }, target = { 0, y - 0.02 * s, 0 }, fov = 0.26,
    key = { 0.5, 0.45, 1 }, key_color = { 1.15, 0.95, 0.75 }, fill = { -1, 0.1, 0.6 }, fill_color = { 0.22, 0.26, 0.32 },
    ambient = { 0.10, 0.09, 0.08 }, rim = { 0.12, 0.10, 0.08 }, background = { 0.20, 0.17, 0.13 },
    size = figure.PORTRAIT.size, colors = figure.PORTRAIT.colors, bones = pose.bones(rig, {}), extra = fig.extra_table,
  })
  -- runs of one colour per row: far fewer rectangles to draw
  local n, rows = figure.PORTRAIT.size, {}
  for row = 0, n - 1 do
    local runs, x = {}, 0
    while x < n do
      local i = (row * n + x) * 3 + 1
      local r, g, b = px:byte(i, i + 2)
      local w = 1
      while x + w < n do
        local j = (row * n + x + w) * 3 + 1
        local r2, g2, b2 = px:byte(j, j + 2)
        if r2 ~= r or g2 ~= g or b2 ~= b then break end
        w = w + 1
      end
      runs[#runs + 1] = { x, w, { r / 255, g / 255, b / 255 } }
      x = x + w
    end
    rows[row + 1] = runs
  end
  fig.portrait = { size = n, rows = rows, pixels = px }
  return fig.portrait
end

function figure.draw_portrait(p, x, y)
  for row, runs in ipairs(p.rows) do
    for _, run in ipairs(runs) do fk.gfx.rect(x + run[1], y + row - 1, run[2], 1, run[3]) end
  end
end

return figure

-- crews spec, people: who someone looks like, from a seed. A look is plain data (numbers and strings), the same for
-- the same seed and options on every machine; people.figure turns it into meshes and a portrait.
--   look.describe(seed, opts) -> look; opts may fix any of: sex ("f" | "m"), age (years), ancestry {african, asian,
--   caucasian} (shares), muscle, weight (0..1), hair (look.HAIR), hair_color, brow_color, iris, skin ({r, g, b}),
--   beard, glasses, headset (booleans).
--   look.uniform(dept, livery, opts) -> dress: the lived-in working uniform (owner's style C) in a doll's colours.
local look = {}

look.ADULT = 1.77 -- every adult is the Commander's height (owner's choice)
look.HAIR = { "crop", "short", "bun", "bob", "bald" }

-- sRGB tones per ancestry, darkest to lightest
local SKIN = {
  african = { { 0.30, 0.19, 0.13 }, { 0.42, 0.27, 0.18 }, { 0.55, 0.37, 0.26 } },
  asian = { { 0.70, 0.55, 0.43 }, { 0.80, 0.64, 0.52 }, { 0.86, 0.72, 0.60 } },
  caucasian = { { 0.76, 0.58, 0.48 }, { 0.84, 0.67, 0.57 }, { 0.92, 0.76, 0.67 } },
}
local HAIR_COLORS = {
  black = { 0.06, 0.05, 0.045 }, dark = { 0.14, 0.10, 0.07 }, brown = { 0.27, 0.17, 0.10 },
  auburn = { 0.42, 0.17, 0.08 }, blond = { 0.62, 0.50, 0.32 }, grey = { 0.55, 0.54, 0.52 }, white = { 0.80, 0.79, 0.77 },
}
local HAIR_BY = { african = { "black", "black", "dark" }, asian = { "black", "black", "dark" },
  caucasian = { "dark", "brown", "brown", "auburn", "blond", "black" } }
local IRIS = { brown = { 0.25, 0.14, 0.07 }, dark = { 0.13, 0.08, 0.05 }, blue = { 0.30, 0.45, 0.62 },
  green = { 0.30, 0.42, 0.25 }, hazel = { 0.40, 0.30, 0.15 } }
local IRIS_BY = { african = { "dark", "brown" }, asian = { "dark", "brown" },
  caucasian = { "blue", "green", "hazel", "brown", "blue" } }
local ORDER = { "african", "asian", "caucasian" }

local function mix(a, b, t)
  return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function pick(rng, list) return list[rng:range(1, #list)] end

-- The ancestry with the largest share
local function main_of(ancestry)
  local best, share = "caucasian", -1
  for _, k in ipairs(ORDER) do
    if (ancestry[k] or 0) > share then best, share = k, ancestry[k] or 0 end
  end
  return best
end

function look.describe(seed, opts)
  opts = opts or {}
  local rng = fk.rng("person", seed)
  local l = { seed = seed }
  l.sex = opts.sex or (rng:chance(0.5) and "f" or "m")
  l.age = opts.age or rng:range(22, 64)
  if opts.ancestry then
    l.ancestry = opts.ancestry
  else
    local main, other = pick(rng, ORDER), pick(rng, ORDER)
    local share = 0.55 + rng:float() * 0.45
    l.ancestry = { [main] = share }
    l.ancestry[other] = (l.ancestry[other] or 0) + 1 - share
  end
  local main = main_of(l.ancestry)
  l.muscle = opts.muscle or 0.3 + rng:float() * 0.45
  l.weight = opts.weight or 0.3 + rng:float() * 0.45
  -- the skin: each ancestry's tone, by its share
  local tone = rng:float()
  if opts.skin then
    l.skin = opts.skin
  else
    l.skin = { 0, 0, 0 }
    for _, k in ipairs(ORDER) do
      local s = l.ancestry[k] or 0
      local t = SKIN[k]
      local c = tone < 0.5 and mix(t[1], t[2], tone * 2) or mix(t[2], t[3], tone * 2 - 1)
      for i = 1, 3 do l.skin[i] = l.skin[i] + c[i] * s end
    end
  end
  -- hair: styles by sex, going grey with age
  local styles = l.sex == "f" and { "bob", "bun", "short", "bob", "crop" } or { "short", "crop", "short", "crop" }
  if l.sex == "m" and l.age > 45 and rng:chance(0.3) then styles = { "bald" } end
  l.hair = opts.hair or pick(rng, styles)
  local base = HAIR_COLORS[pick(rng, HAIR_BY[main])]
  local grey = math.max(0, math.min(1, (l.age - 38) / 30 + (rng:float() - 0.5) * 0.4))
  l.hair_color = opts.hair_color or mix(base, l.age > 62 and HAIR_COLORS.white or HAIR_COLORS.grey, grey)
  l.brow_color = opts.brow_color or mix(mix(l.hair_color, { 0.05, 0.04, 0.035 }, 0.3), l.skin, 0.25)
  l.iris = opts.iris or IRIS[pick(rng, IRIS_BY[main])]
  l.beard = opts.beard
  if l.beard == nil then l.beard = l.sex == "m" and l.age >= 18 and rng:chance(0.3) end
  l.glasses = opts.glasses
  if l.glasses == nil then l.glasses = l.age > 40 and rng:chance(0.25) end
  l.headset = opts.headset or false
  l.face = rng:int() -- the face of their own: picked from the face targets by people.figure
  l.height = l.age >= 18 and look.ADULT or look.ADULT * (0.55 + 0.45 * math.max(0, l.age - 6) / 12)
  return l
end

-- Uniform colours: muted working colours from the doll's livery; department trims as in the Crews Plan.
look.TRIM = { command = { 0.85, 0.65, 0.13 }, flight = { 0.24, 0.50, 0.85 }, eng = { 0.88, 0.54, 0.17 },
  science = { 0.23, 0.65, 0.42 }, med = { 0.85, 0.33, 0.29 }, ops = { 0.54, 0.57, 0.61 } }
local CLOTH = { { 0.36, 0.33, 0.22 }, { 0.27, 0.30, 0.22 }, { 0.40, 0.27, 0.17 }, { 0.26, 0.28, 0.30 } }
local PHYSICAL = { eng = true, ops = true, flight = true }

-- dept: a key of look.TRIM; livery: 1..4 (the doll's colour); opts: {child = true} for children's own clothes,
-- seed for their colour.
function look.uniform(dept, livery, opts)
  opts = opts or {}
  if opts.child then
    local rng = fk.rng("clothes", opts.seed or 0)
    local c = { 0.25 + rng:float() * 0.5, 0.25 + rng:float() * 0.5, 0.25 + rng:float() * 0.5 }
    return { cloth = c, trim = c, belt = mix(c, { 0, 0, 0 }, 0.4), shoes = { 0.12, 0.12, 0.13 }, sleeves = "long", collar = false }
  end
  local cloth = CLOTH[((livery or 1) - 1) % #CLOTH + 1]
  return { cloth = cloth, trim = look.TRIM[dept] or look.TRIM.ops, belt = { 0.16, 0.11, 0.07 },
    shoes = { 0.06, 0.055, 0.05 }, sleeves = PHYSICAL[dept] and "rolled" or "long" }
end

return look

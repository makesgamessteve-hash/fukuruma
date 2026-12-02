-- crews spec: the crews' bonuses, asked for where each factor is computed, so they compose with research and the doll
-- modules by multiplying the same numbers. crews.lua says who gives what (bonus.source); this module has no other
-- dependencies, so any system can ask it.
--   bonus.factor(key, doll) -> the product of the bonuses for key (1 when none): a written officer's full value, a
--     generated one's half way to 1
--   bonus.sum(key, doll) -> the sum (additive bonuses: rivals' reputation), a generated officer's half
--   bonus.has(key, doll) -> whether anyone gives it (one-off effects)
-- doll: a doll (only its crew), a doll kind (the crews of dolls of that kind) or nil (every crew in the chain).
local bonus = {}

bonus.source = nil -- function(key) -> {{doll id, doll kind, value, written}, ...} or nil (crews.lua; read only)

-- Calls f(value, written) for each bonus for key from the matching dolls (no tables made: asked many times a tick).
local function each(key, doll, f)
  local list = bonus.source and bonus.source(key)
  if not list then return end
  local id = type(doll) == "table" and doll.id
  for _, e in ipairs(list) do
    if doll == nil or e[1] == id or e[2] == doll then f(e[3], e[4]) end
  end
end

function bonus.factor(key, doll)
  local x = 1
  each(key, doll, function(v, written) x = x * (written and v or 1 + (v - 1) / 2) end)
  return x
end

function bonus.sum(key, doll)
  local x = 0
  each(key, doll, function(v, written) x = x + (written and v or v / 2) end)
  return x
end

function bonus.has(key, doll)
  local found = false
  each(key, doll, function() found = true end)
  return found
end

return bonus

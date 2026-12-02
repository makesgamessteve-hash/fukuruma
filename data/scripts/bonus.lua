-- crews spec: the crews' bonuses, asked for where each factor is computed, so they compose with research and the doll
-- modules by multiplying the same numbers. crews.lua says who gives what (bonus.source); this module has no other
-- dependencies, so any system can ask it.
--   bonus.factor(key, doll) -> the product of the bonuses for key (1 when none): a written officer's full value, a
--     generated one's half way to 1
--   bonus.sum(key, doll) -> the sum (additive bonuses: rivals' reputation), a generated officer's half
--   bonus.has(key, doll) -> whether anyone gives it (one-off effects)
-- doll: a doll (only its crew), a doll kind (the crews of dolls of that kind) or nil (every crew in the chain).
local bonus = {}

bonus.source = nil -- function(key, doll) -> {{value, written}, ...} (crews.lua)

local function each(key, doll) return bonus.source and bonus.source(key, doll) or {} end

function bonus.factor(key, doll)
  local f = 1
  for _, b in ipairs(each(key, doll)) do f = f * (b[2] and b[1] or 1 + (b[1] - 1) / 2) end
  return f
end

function bonus.sum(key, doll)
  local s = 0
  for _, b in ipairs(each(key, doll)) do s = s + (b[2] and b[1] or b[1] / 2) end
  return s
end

function bonus.has(key, doll) return #each(key, doll) > 0 end

return bonus

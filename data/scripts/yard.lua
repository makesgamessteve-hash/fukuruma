-- The Harbour yard (progression spec: credit sinks): a desk in Harbour's concourse (F) where credits buy
--   repairs: a damaged doll (chain.DAMAGED: slower, its sensors shorter) made whole, for its size times its damage;
--   the drive: three steps of the jump's range (universe.range_factor), the only way to the farther tiers;
--   licences: the contract tiers the mission board may offer (contracts.licence), one tier after another.
-- Simulation state (kept beside the economy's): the drive's steps and the highest licence held.
local sim = require("fk.sim")
local chain = require("chain")
local dolls = require("dolls")
local economy = require("economy")

local S = require("strings").t

local yard = {}

yard.DRIVE = { { 600, 1.5 }, { 2000, 1.4 }, { 5000, 1.3 } } -- {credits, range factor} a step
yard.LICENCE = { [2] = 500, [3] = 1500, [4] = 3500, [5] = 7000 } -- credits for the licence to a tier
yard.REPAIR = { walker = 200, land_explorer = 500, continental_explorer = 900, drop_ship = 1400, space_station = 2200,
  jump_ship = 3000 } -- credits to rebuild a wreck (damage 1); less damage, less
local OLD_DRIVE = { "drive_tuning", "drive_harmonics", "drive_resonance" } -- (research projects before the yard sold them)

function yard.state()
  local s = sim.get(economy.id, "yard")
  if not s then -- (a new game, or a save from before the yard: its researched drive steps carried over)
    s = { drive = 0, licence = 1 }
    local done = require("research").state().done
    while OLD_DRIVE[s.drive + 1] and done[OLD_DRIVE[s.drive + 1]] do s.drive = s.drive + 1 end
    sim.set(economy.id, "yard", s)
  end
  return s
end

function yard.licence() return yard.state().licence end

-- How far the drive's steps stretch the jump.
function yard.range_factor()
  if not (economy.id and sim.alive(economy.id)) then return 1 end
  local f = 1
  for i = 1, yard.state().drive do f = f * yard.DRIVE[i][2] end
  return f
end

-- The damaged dolls of the chain: {kind, damage, fix = function() (made whole)}: those out, those kept docked whole,
-- and those in a hold (their damage kept by kind: chain.lua's recall).
function yard.damaged()
  local out = {}
  local function add(kind, damage, fix) if damage and damage > 0 and yard.REPAIR[kind] then out[#out + 1] = { kind = kind, damage = damage, fix = fix } end end
  for _, d in ipairs(chain.state().dolls) do
    add(d.kind, d.damage, function() d.damage = nil end)
    for kind, k in pairs(d.kept or {}) do add(kind, k.damage, function() k.damage = nil end) end
  end
  for _, d in ipairs(chain.state().dolls) do
    local kinds = {}
    for kind in pairs(d.damaged or {}) do kinds[#kinds + 1] = kind end
    table.sort(kinds) -- (the same order every time)
    for _, kind in ipairs(kinds) do add(kind, d.damaged[kind], function() d.damaged[kind] = nil end) end
  end
  return out
end

-- A price at the yard, less the crews' discounts (an officer's closing choice: bonus key "yard").
local function cost(p) return math.max(1, math.floor(p * require("bonus").factor("yard") + 0.5)) end
yard.cost = cost

-- A repair's price: free while a free repair is owed (an officer's closing choice), else its size times its damage.
function yard.repair_price(e)
  if (yard.state().free or 0) > 0 then return 0 end
  return cost(yard.REPAIR[e.kind] * e.damage)
end

local function pay(price, what)
  local e = economy.state()
  if e.credits < price then return false end
  e.credits = e.credits - price
  sim.emit("bought", { position = { chain.suit().x, chain.suit().y, chain.suit().z }, what = what, strength = 0.5 })
  return true
end

-- Buys the repair of damaged doll e, the drive's next step, or the next licence; returns whether it did.
function yard.repair(e)
  local price = yard.repair_price(e)
  if not pay(price, dolls.by_id[e.kind].name:upper()) then return false end
  if price == 0 then yard.state().free = yard.state().free - 1 end
  e.fix()
  return true
end

function yard.buy_drive()
  local s = yard.state()
  local step = yard.DRIVE[s.drive + 1]
  if not step or not pay(cost(step[1]), S("yard.drive_bought", s.drive + 1)) then return false end
  s.drive = s.drive + 1
  return true
end

function yard.buy_licence()
  local s = yard.state()
  local price = yard.LICENCE[s.licence + 1]
  if not price or not pay(cost(price), S("yard.licence_bought", s.licence + 1)) then return false end
  s.licence = s.licence + 1
  local c = require("contracts").state()
  if not c.active then c.offers = nil end -- (the board posts again, from the wider list)
  return true
end

local function priced(text, price) return text .. ": " .. price .. (economy.state().credits < price and S("yard.short") or "") end

function yard.install()
  local dialogue, universe = require("dialogue"), require("universe")
  universe.range_factor = yard.range_factor
  require("contracts").licence = yard.licence
  chain.fixtures.yard = {
    hint = function() return S("hint.yard") end,
    act = function() if not dialogue.open() then dialogue.menu("yard", "yard") end end,
  }
  dialogue.register("yard", { start = {}, nodes = {
    yard = {
      text = function()
        local s = yard.state()
        return S("yard.text", economy.state().credits, math.floor(universe.reach() + 0.5), s.licence)
      end,
      options = function()
        local s, out = yard.state(), {}
        for _, e in ipairs(yard.damaged()) do
          out[#out + 1] = { priced(S("yard.repair", dolls.by_id[e.kind].name:upper(), math.floor(e.damage * 100 + 0.5)), yard.repair_price(e)),
            go = "yard", act = function() yard.repair(e) end }
        end
        local step = yard.DRIVE[s.drive + 1]
        if step then
          out[#out + 1] = { priced(S("yard.drive", s.drive + 1, math.floor(universe.reach() * step[2] + 0.5)), cost(step[1])), go = "yard",
            act = function() yard.buy_drive() end }
        end
        local price = yard.LICENCE[s.licence + 1]
        if price then
          out[#out + 1] = { priced(S("yard.licence", s.licence + 1, S("risk." .. (s.licence + 1))), cost(price)), go = "yard",
            act = function() yard.buy_licence() end }
        end
        out[#out + 1] = { S("board.leave") }
        return out
      end },
  } })
end

return yard

-- Economy (trading, crafting and outposts specs). What the Commander carries: credits, samples (taken on foot from
-- creatures and hazards: F within reach), goods and crafted items. Each settlement is a market (natives curious or
-- friendlier trade): its prices come from the world's seed (a named stream) per good, rise as it is bought from and
-- fall as it is sold to, and its people's reputation gives a discount. The workshop (K, inside a doll or at an
-- outpost) crafts from recipes; an outpost kit builds an outpost on foot (H), and modules make it more: power
-- (it restores the suit nearby), storage, a landing pad and a scanner (it scans around itself like a Walker).
-- All of it is simulation state; recipes, goods and modules are data open to mods.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")
local factions = require("factions")
local settlements = require("settlements")
local dialogue = require("dialogue")
local bonus = require("bonus") -- (crews spec: the officers' bonuses)

local economy = {}

economy.GOODS = { { "ore", 20 }, { "spice", 35 }, { "crystal", 60 }, { "tools", 45 } } -- {name, base price}
economy.SAMPLE = { grazer = true, vent = true, gas_pocket = true, radiation = true, predator = "stunned" }
economy.REACH = 4             -- metres to take a sample
economy.STEP = 0.06           -- price change for each one bought or sold
economy.SPREAD = 0.85         -- what a market pays of its price
economy.OUTPOST_REACH = 20    -- metres to work on an outpost
economy.RECIPES = { -- {id, name, needs = {goods and samples}, makes}
  { "filter", "FILTER CARTRIDGE", needs = { spice = 1, gas_pocket = 1 } },
  { "repair", "REPAIR KIT", needs = { ore = 2 } },
  { "outpost", "OUTPOST KIT", needs = { ore = 3, tools = 1 } },
  { "cell", "POWER CELL", needs = { crystal = 1, ore = 1 } }, -- (survival.lua: used when the suit's power runs out)
  { "air", "AIR CANISTER", needs = { spice = 1, ore = 1 } },  -- (used when its oxygen runs out)
}
economy.MODULES = { { "power", { ore = 1 } }, { "storage", { tools = 1 } }, { "pad", { ore = 2 } }, { "scanner", { crystal = 1 } } }
-- Doll modules, fitted in the workshop to the doll the Commander is in (beyond the sensor suites, research.lua): their
-- effects are read where they matter (living.lua: speed and air; survival.lua: damage). {id, name, needs}.
economy.DOLL_MODULES = {
  { "booster", "BOOSTER ENGINES", needs = { ore = 2, crystal = 1 } },   -- a quarter more top speed
  { "plating", "ARMOUR PLATING", needs = { ore = 3 } },                 -- half the damage from below
  { "pantry", "PANTRY", needs = { tools = 1, spice = 1 } },             -- a second galley's worth of meals
  { "scrubbers", "AIR SCRUBBERS", needs = { tools = 1, crystal = 1 } }, -- life support wears half as fast
}

-- Whether doll d has module id fitted.
function economy.fitted(d, id) return d.modules ~= nil and d.modules[id] == true end


function economy.state() return sim.get(economy.id, "economy") end

-- How many of a good or sample the Commander has.
function economy.has(name)
  local s = economy.state()
  return s.goods[name] or s.samples[name] or 0
end

local function take(needs)
  local s = economy.state()
  for name, n in pairs(needs) do
    if economy.has(name) < n then return false end
  end
  for name, n in pairs(needs) do
    if s.goods[name] then s.goods[name] = s.goods[name] - n else s.samples[name] = s.samples[name] - n end
  end
  return true
end

local function fit(m) -- to the doll the Commander is in
  local d = chain.walking() and chain.find(chain.walking().doll) or chain.current()
  if d.kind == "exosuit" or economy.fitted(d, m[1]) or not take(m.needs) then return end
  d.modules = d.modules or {}
  d.modules[m[1]] = true
  if m[1] == "pantry" then d.stores = (d.stores or 0) + require("living").STORES end
  sim.emit("crafted", { position = { d.x, d.y, d.z }, strength = 0.4 })
end

local function cost_text(needs)
  local names = {}
  for name in pairs(needs) do names[#names + 1] = name end
  table.sort(names)
  for i, name in ipairs(names) do names[i] = needs[name] .. " " .. name:upper():gsub("_", " ") end
  return table.concat(names, ", ")
end

-- Markets ------------------------------------------------------------------------------------------------------------

-- A market's price of good g (index) when the Commander buys (selling: true when the Commander sells).
function economy.price(market, g, selling)
  local key, si = market:match("^(.*)#(%d+)$")
  local rng = fk.rng("market", key, tonumber(si), g)
  local factor = 0.6 + rng:float()
  local delta = (economy.state().deltas[market] or {})[g] or 0
  local rep = factions.reputation(factions.of(key).natives)
  local p = economy.GOODS[g][2] * factor * (1 + economy.STEP * delta) * (1 - rep / 400)
  if selling then p = p * economy.SPREAD * (1 + rep / 200) else p = p * bonus.factor("prices") end -- (crews: the quartermaster)
  return math.max(1, math.floor(p + 0.5))
end

-- Currencies: credits are the spacefarers' money; each native people has its own, with a name and a value in credits
-- from its seed. Their markets price in it; an exchange at the market turns credits into it and back, for a fee.
economy.FEE = 0.1 -- the exchange's share
local MONEY = { "shells", "beads", "scales", "rings", "tallies", "seeds" }

-- The currency of world key's natives: {id, name, rate (credits for one)}.
function economy.currency(key)
  local f = factions.of(key).natives
  local rng = fk.rng("currency", f.id)
  local name = f.name:sub(1, 1) .. f.name:sub(2):lower() .. " " .. MONEY[rng:range(1, #MONEY)]
  return { id = f.id, name = name, rate = 0.5 + math.floor(rng:float() * 25) / 10 }
end

-- How much of a currency the Commander holds (credits when id is nil).
function economy.money(id)
  local s = economy.state()
  if not id then return s.credits end
  s.wallet = s.wallet or {} -- (saves from before the currencies have none)
  return s.wallet[id] or 0
end

local function pay(id, amount) -- adds (or, negative, takes) money
  local s = economy.state()
  if not id then s.credits = s.credits + amount return end
  s.wallet = s.wallet or {}
  s.wallet[id] = (s.wallet[id] or 0) + amount
end

-- A market's price in its people's currency.
function economy.local_price(market, g, selling)
  local key = market:match("^(.*)#%d+$")
  return math.max(1, math.floor(economy.price(market, g, selling) / economy.currency(key).rate + 0.5))
end

-- Exchanges at a market: credits into its currency (to = true) or back, amount in what is given.
function economy.exchange(market, amount, to)
  local c = economy.currency(market:match("^(.*)#%d+$"))
  if to then
    if economy.money() < amount then return false end
    pay(nil, -amount)
    pay(c.id, math.floor(amount / c.rate * (1 - economy.FEE)))
  else
    if economy.money(c.id) < amount then return false end
    pay(c.id, -amount)
    pay(nil, math.floor(amount * c.rate * (1 - economy.FEE)))
  end
  sim.emit("trade", { position = { chain.suit().x, chain.suit().y + 1, chain.suit().z }, strength = 0.2 })
  return true
end

local function trade(o, buying)
  local s, g = economy.state(), o.good
  local name = economy.GOODS[g][1]
  local c = economy.currency(o.market:match("^(.*)#%d+$"))
  s.deltas[o.market] = s.deltas[o.market] or {}
  local d = s.deltas[o.market]
  if buying then
    local p = economy.local_price(o.market, g, false)
    if economy.money(c.id) < p then return end
    pay(c.id, -p)
    s.goods[name], d[g] = s.goods[name] + 1, (d[g] or 0) + 1
  else
    if s.goods[name] < 1 then return end
    pay(c.id, economy.local_price(o.market, g, true))
    s.goods[name], d[g] = s.goods[name] - 1, (d[g] or 0) - 1
  end
  sim.emit("trade", { position = { chain.suit().x, chain.suit().y + 1, chain.suit().z }, strength = 0.2 })
end

dialogue.register("market", { start = {}, nodes = {
  market = {
    text = function(o)
      local g, c = economy.GOODS[o.good], economy.currency(o.market:match("^(.*)#%d+$"))
      return string.format("MARKET. %d %s. %s: BUY %d, SELL %d, YOU HAVE %d.", economy.money(c.id), c.name:upper(), g[1]:upper(),
        economy.local_price(o.market, o.good, false), economy.local_price(o.market, o.good, true), economy.has(g[1]))
    end,
    options = function(o)
      local nxt = economy.GOODS[o.good % #economy.GOODS + 1][1]
      return { { "Next: " .. nxt, go = "market", act = function(open) open.good = open.good % #economy.GOODS + 1 end },
        { "Buy one", go = "market", act = function(open) trade(open, true) end },
        { "Sell one", go = "market", act = function(open) trade(open, false) end },
        { "Exchange", go = "exchange" } }
    end },
  exchange = {
    text = function(o)
      local c = economy.currency(o.market:match("^(.*)#%d+$"))
      return string.format("EXCHANGE. ONE OF THE %s IS WORTH %.1f CREDITS; THE EXCHANGE KEEPS %d%%. CREDITS %d, %s %d.",
        c.name:upper(), c.rate, math.floor(economy.FEE * 100 + 0.5), economy.money(), c.name:upper(), economy.money(c.id))
    end,
    options = function()
      return { { "10 credits into theirs", go = "exchange", act = function(open) economy.exchange(open.market, 10, true) end },
        { "10 of theirs into credits", go = "exchange", act = function(open) economy.exchange(open.market, 10, false) end },
        { "Back to the market", go = "market" }, { "Done" } }
    end },
} })

dialogue.EFFECTS.market = function() -- (the natives' tree: "Trade.")
  local p = chain.suit()
  local h = settlements.native_near(p.x, p.z, settlements.TALK * 2)
  dialogue.menu("market", "market", { market = sensors.state().world .. "#" .. (h and h.settlement or 1), good = 1 })
end

-- The workshop ------------------------------------------------------------------------------------------------------

-- The outpost on the current world within reach of the suit, or nil.
function economy.outpost_near()
  local key = sensors.state().world
  local o = key and economy.state().outposts[key]
  if not o then return nil end
  local p = chain.suit()
  local dx, dz = o.x - p.x, o.z - p.z
  return dx * dx + dz * dz < economy.OUTPOST_REACH * economy.OUTPOST_REACH and o or nil
end

local function craft(r)
  if take(r.needs) then
    local items = economy.state().items
    items[r[1]] = (items[r[1]] or 0) + 1
    sim.emit("crafted", { position = { chain.suit().x, chain.suit().y + 1, chain.suit().z }, strength = 0.4 })
  end
end

local function add_module(m)
  local o = economy.outpost_near()
  if o and not o.modules[m[1]] and take(m[2]) then
    o.modules[m[1]] = true
    sim.emit("crafted", { position = { o.x, chain.ground(o.x, o.z) + 1, o.z }, strength = 0.4 })
  end
end

dialogue.register("workshop", { start = {}, nodes = {
  workshop = {
    text = function()
      local s = economy.state()
      return string.format("WORKSHOP. CREDITS %d. ORE %d SPICE %d CRYSTAL %d TOOLS %d.", s.credits, s.goods.ore, s.goods.spice,
        s.goods.crystal, s.goods.tools)
    end,
    options = function()
      local out = { { "Craft", go = "craft" }, { "Research", go = "lab" } }
      if economy.outpost_near() then out[#out + 1] = { "Outpost modules", go = "modules" }
      elseif not chain.on_foot() then out[#out + 1] = { "Doll modules", go = "dollmods" } end
      out[#out + 1] = { "Done" }
      return out
    end },
  craft = {
    text = function()
      local lines = {}
      for _, r in ipairs(economy.RECIPES) do lines[#lines + 1] = r[2] .. " (" .. (economy.state().items[r[1]] or 0) .. "): " .. cost_text(r.needs) .. "." end
      return table.concat(lines, " ")
    end,
    options = function(o) -- (two recipes a page: the menu has four keys)
      local out, page = {}, o.page or 0
      for i = page * 2 + 1, math.min(#economy.RECIPES, page * 2 + 2) do
        local r = economy.RECIPES[i]
        out[#out + 1] = { "Make a " .. r[2]:lower(), go = "craft", act = function() craft(r) end }
      end
      out[#out + 1] = { "More", go = "craft", act = function(open) open.page = (page + 1) % math.ceil(#economy.RECIPES / 2) end }
      out[#out + 1] = { "Back", go = "workshop", act = function(open) open.page = nil end }
      return out
    end },
  modules = {
    text = function()
      local o, lines = economy.outpost_near(), {}
      for _, m in ipairs(economy.MODULES) do
        lines[#lines + 1] = m[1]:upper() .. (o and o.modules[m[1]] and " (BUILT)" or ": " .. cost_text(m[2])) .. "."
      end
      return "OUTPOST. " .. table.concat(lines, " ")
    end,
    options = function()
      local out, o = {}, economy.outpost_near()
      for _, m in ipairs(economy.MODULES) do
        if #out < 3 and o and not o.modules[m[1]] then out[#out + 1] = { "Build the " .. m[1], go = "modules", act = function() add_module(m) end } end
      end
      out[#out + 1] = { "Back", go = "workshop" }
      return out
    end },
  dollmods = {
    text = function()
      local d = chain.walking() and chain.find(chain.walking().doll) or chain.current()
      local lines = {}
      for _, m in ipairs(economy.DOLL_MODULES) do
        lines[#lines + 1] = m[2] .. (economy.fitted(d, m[1]) and " (FITTED)" or ": " .. cost_text(m.needs)) .. "."
      end
      return "MODULES FOR THIS DOLL. " .. table.concat(lines, " ")
    end,
    options = function()
      local d = chain.walking() and chain.find(chain.walking().doll) or chain.current()
      local out = {}
      for _, m in ipairs(economy.DOLL_MODULES) do
        if #out < 3 and not economy.fitted(d, m[1]) then out[#out + 1] = { "Fit " .. m[2]:lower(), go = "dollmods", act = function() fit(m) end } end
      end
      out[#out + 1] = { "Back", go = "workshop" }
      return out
    end },
} })

-- Samples and outposts ----------------------------------------------------------------------------------------------

local function sample_target()
  if chain.current().kind ~= "exosuit" or chain.state().walk then return nil end
  local p = chain.suit()
  for _, h in ipairs(sensors.hazards()) do
    local rule = economy.SAMPLE[h.kind]
    local dx, dz = h.x - p.x, h.z - p.z
    if rule and not h.sampled and dx * dx + dz * dz < economy.REACH * economy.REACH
      and (rule == true or h.dead or (h.stunned and h.stunned > sim.tick)) then return h end
  end
end

function economy.install()
  economy.id = sim.create()
  sim.set(economy.id, "economy", { credits = 100, samples = {}, goods = { ore = 0, spice = 0, crystal = 0, tools = 0 },
    items = {}, deltas = {}, outposts = {}, exotic = {} })
  chain.hands[#chain.hands + 1] = {
    hint = function()
      local h = sample_target()
      return h and ("TAKE A SAMPLE: " .. sensors.HAZARDS[h.kind].name) or nil
    end,
    act = function()
      local h = sample_target()
      if not h then return end
      h.sampled = true
      local s = economy.state().samples
      s[h.kind] = (s[h.kind] or 0) + 1
      sim.emit("sample", { position = { h.x, chain.ground(h.x, h.z) + 0.5, h.z }, strength = 0.3 })
    end,
  }
  sim.on("workshop", function() -- in a doll, or on foot at an outpost
    if dialogue.open() or (chain.on_foot() and not economy.outpost_near()) then return end
    dialogue.menu("workshop", "workshop")
  end)
  sim.on("outpost", function() -- an outpost kit unpacked where the suit stands (one per world)
    local s, key = economy.state(), sensors.state().world
    if not chain.on_foot() or not key or s.outposts[key] or (s.items.outpost or 0) < 1 then return end
    s.items.outpost = s.items.outpost - 1
    local p = chain.suit()
    s.outposts[key] = { x = p.x + 6, z = p.z, modules = {}, built = sim.tick }
    sim.emit("outpost", { position = { p.x + 6, p.y, p.z }, strength = 0.8 })
  end)
end

-- Each tick: an artifact found gives exotic matter (once a world); outposts' power restores the suit, their scanners
-- scan.
function economy.tick(restore)
  local s, key = economy.state(), sensors.state().world
  if not key then return end
  if not s.exotic[key] and require("artifacts").progress(key).solved then
    s.exotic[key] = true
    s.samples.exotic = (s.samples.exotic or 0) + 1
  end
  local o = s.outposts[key]
  if not o then return end
  if o.modules.power and economy.outpost_near() then restore() end
  if o.modules.scanner and sim.tick % sensors.PASSIVE == 0 then
    sensors.scan({ kind = "walker", x = o.x, y = chain.ground(o.x, o.z) + 10, z = o.z }, false)
  end
end

-- Draws the outpost on the current world (presentation): a hab, and its modules.
function economy.draw(state, eye)
  local key = sensors.state().world
  local o = key and economy.state().outposts[key]
  if not o then return 0 end
  local hull, mat4 = require("dolls.hull"), require("mat4")
  local sig = "h"
  for _, m in ipairs(economy.MODULES) do sig = sig .. (o.modules[m[1]] and m[1]:sub(1, 2) or "") end
  if state.sig ~= sig then
    local c, d = { 0.8, 0.8, 0.78 }, require("look").TRIM
    local parts = { { "box", at = { 0, 1.5, 0 }, size = { 6, 3, 6 }, color = c }, { "box", at = { 0, 3.2, 0 }, size = { 6.4, 0.4, 6.4 }, color = d } }
    if o.modules.power then parts[#parts + 1] = { "box", at = { 6, 0.3, 0 }, size = { 4, 0.2, 3 }, color = { 0.1, 0.15, 0.35 } } end
    if o.modules.storage then parts[#parts + 1] = { "box", at = { -5, 1.2, 0 }, size = { 3, 2.4, 4 }, color = d } end
    if o.modules.pad then parts[#parts + 1] = { "box", at = { 0, 0.1, 12 }, size = { 12, 0.2, 12 }, color = { 0.58, 0.6, 0.62 } } end
    if o.modules.scanner then parts[#parts + 1] = { "box", at = { 0, 6, 0 }, size = { 0.3, 5, 0.3 }, color = d } end
    state.sig, state.mesh = sig, fk.gfx.mesh(hull.build(parts, 1))
  end
  local y = chain.ground(o.x, o.z)
  fk.gfx.draw(state.mesh, mat4.translation(o.x, y, o.z), { roughness = 0.5, metalness = 0.4 })
  fk.gfx.light({ position = { o.x, y + 4, o.z }, color = { 1, 0.96, 0.9 }, intensity = 16, radius = 25 })
  return 1
end

return economy

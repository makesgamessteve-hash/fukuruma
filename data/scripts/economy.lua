-- Economy (trading, crafting and outposts specs). What the Commander carries: credits, samples (taken on foot from
-- creatures and hazards: F within reach), goods and crafted items. Each settlement is a market in credits (natives
-- curious or friendlier trade): its prices come from the world's seed (a named stream) per good, rise as it is bought
-- from and fall as it is sold to, and its people's reputation gives a discount. The workshop (K, inside a doll or at
-- an outpost) makes everything from one list: the suit's items, the modules of the doll the Commander is in, and an
-- outpost's modules. An outpost kit builds an outpost on foot (H), and its modules make it more: power (it restores
-- the suit nearby), storage, a landing pad and a scanner (it scans around itself like a Walker).
-- All of it is simulation state; the workshop's list and the goods are data open to mods.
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
-- The workshop's list: {id, name, needs = {goods and samples}, goes = where it goes}. "suit": one more of the item;
-- "doll": fitted to the doll the Commander is in (beyond the sensor suites, research.lua), its effect read where it
-- matters (living.lua: speed and upkeep; survival.lua and dangers.lua: damage); "outpost": built at the outpost at hand.
economy.WORKSHOP = {
  { "filter", "FILTER CARTRIDGE", needs = { spice = 1, gas_pocket = 1 }, goes = "suit" },
  { "repair", "REPAIR KIT", needs = { ore = 2 }, goes = "suit" },
  { "outpost", "OUTPOST KIT", needs = { ore = 3, tools = 1 }, goes = "suit" },
  { "cell", "POWER CELL", needs = { crystal = 1, ore = 1 }, goes = "suit" }, -- (survival.lua: used when the suit's power runs out)
  { "air", "AIR CANISTER", needs = { spice = 1, ore = 1 }, goes = "suit" },  -- (used when its oxygen runs out)
  { "booster", "BOOSTER ENGINES", needs = { ore = 2, crystal = 1 }, goes = "doll" },   -- a quarter more top speed
  { "plating", "ARMOUR PLATING", needs = { ore = 3 }, goes = "doll" },                 -- half the damage from below
  { "pantry", "PANTRY", needs = { tools = 1, spice = 1 }, goes = "doll" },             -- a second galley's worth of meals
  { "scrubbers", "AIR SCRUBBERS", needs = { tools = 1, crystal = 1 }, goes = "doll" }, -- half the upkeep from life support
  { "power", "POWER MODULE", needs = { ore = 1 }, goes = "outpost" },
  { "storage", "STORAGE MODULE", needs = { tools = 1 }, goes = "outpost" },
  { "pad", "LANDING PAD", needs = { ore = 2 }, goes = "outpost" },
  { "scanner", "SCANNER MAST", needs = { crystal = 1 }, goes = "outpost" },
}
economy.PAGE = 7 -- (keys 1 to 9: seven entries, "more" and "back")

-- Whether doll d has module id fitted.
function economy.fitted(d, id) return d.modules ~= nil and d.modules[id] == true end


-- Credits for one of a people's former currency (faction id), as its seed made it: for saves that hold some.
local function old_rate(id)
  local rng = fk.rng("currency", id)
  rng:range(1, 6) -- (the money's name, drawn first)
  return 0.5 + math.floor(rng:float() * 25) / 10
end

function economy.state()
  local s = sim.get(economy.id, "economy")
  if s.wallet then -- a save from before markets traded in credits: its peoples' money turned into credits
    local ids = {}
    for id in pairs(s.wallet) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do s.credits = s.credits + math.floor(s.wallet[id] * old_rate(id)) end
    s.wallet = nil
  end
  return s
end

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

-- The doll the Commander is in (walking its decks or at its controls): where "doll" entries go.
local function in_doll() return chain.walking() and chain.find(chain.walking().doll) or chain.current() end

local function fit(m) -- to the doll the Commander is in
  local d = in_doll()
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

local function trade(o, buying)
  local s, g = economy.state(), o.good
  local name = economy.GOODS[g][1]
  s.deltas[o.market] = s.deltas[o.market] or {}
  local d = s.deltas[o.market]
  if buying then
    local p = economy.price(o.market, g, false)
    if s.credits < p then return end
    s.credits, s.goods[name], d[g] = s.credits - p, s.goods[name] + 1, (d[g] or 0) + 1
  else
    if s.goods[name] < 1 then return end
    s.credits, s.goods[name], d[g] = s.credits + economy.price(o.market, g, true), s.goods[name] - 1, (d[g] or 0) - 1
  end
  sim.emit("trade", { position = { chain.suit().x, chain.suit().y + 1, chain.suit().z }, strength = 0.2 })
end

dialogue.register("market", { start = {}, nodes = {
  market = {
    text = function(o)
      local g = economy.GOODS[o.good]
      return string.format("MARKET. CREDITS %d. %s: BUY %d, SELL %d, YOU HAVE %d.", economy.state().credits, g[1]:upper(),
        economy.price(o.market, o.good, false), economy.price(o.market, o.good, true), economy.has(g[1]))
    end,
    options = function(o)
      local nxt = economy.GOODS[o.good % #economy.GOODS + 1][1]
      return { { "Next: " .. nxt, go = "market", act = function(open) open.good = open.good % #economy.GOODS + 1 end },
        { "Buy one", go = "market", act = function(open) trade(open, true) end },
        { "Sell one", go = "market", act = function(open) trade(open, false) end },
        { "Done" } }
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

-- Makes entry e of the workshop's list, if the goods are there: one more of a suit item, a module fitted or built.
local function make(e)
  local o = e.goes == "outpost" and economy.outpost_near()
  if e.goes == "doll" then return fit(e) end
  if e.goes == "outpost" and (not o or o.modules[e[1]]) then return end
  if not take(e.needs) then return end
  local p = chain.suit()
  if o then
    o.modules[e[1]] = true
    p = { x = o.x, y = chain.ground(o.x, o.z), z = o.z }
  else
    local items = economy.state().items
    items[e[1]] = (items[e[1]] or 0) + 1
  end
  sim.emit("crafted", { position = { p.x, p.y + 1, p.z }, strength = 0.4 })
end

-- What the workshop offers here: the suit's items; aboard, the modules this doll lacks; at an outpost, its unbuilt
-- modules.
function economy.offered()
  local out, o, d = {}, economy.outpost_near(), not chain.on_foot() and in_doll()
  for _, e in ipairs(economy.WORKSHOP) do
    if e.goes == "suit" or (e.goes == "doll" and d and not economy.fitted(d, e[1]))
      or (e.goes == "outpost" and o and not o.modules[e[1]]) then out[#out + 1] = e end
  end
  return out
end

local WHERE = { suit = "", doll = " (this doll)", outpost = " (outpost)" }

-- An entry's line in the list: its name, where it goes or how many the Commander has, and what it takes.
local function entry_label(e)
  local n = e.goes == "suit" and " (" .. (economy.state().items[e[1]] or 0) .. ")" or WHERE[e.goes]
  return (e[2]:lower():gsub("^%l", string.upper)) .. n .. ": " .. cost_text(e.needs):lower()
end

dialogue.register("workshop", { start = {}, nodes = {
  workshop = {
    text = function()
      local s = economy.state()
      return string.format("WORKSHOP. CREDITS %d. ORE %d SPICE %d CRYSTAL %d TOOLS %d.", s.credits, s.goods.ore, s.goods.spice,
        s.goods.crystal, s.goods.tools)
    end,
    options = function() return { { "Make", go = "make" }, { "Research", go = "lab" }, { "Done" } } end },
  make = {
    text = function()
      local s = economy.state()
      return string.format("MAKE. YOU HAVE ORE %d, SPICE %d, CRYSTAL %d, TOOLS %d.", s.goods.ore, s.goods.spice, s.goods.crystal,
        s.goods.tools)
    end,
    options = function(o)
      local list, out, first = economy.offered(), {}, (o.page or 0) * economy.PAGE + 1
      if first > #list then first, o.page = 1, 0 end -- (the last page emptied by fitting or building)
      for i = first, math.min(#list, first + economy.PAGE - 1) do
        local e = list[i]
        out[#out + 1] = { entry_label(e), go = "make", act = function() make(e) end }
      end
      if #list > economy.PAGE then
        out[#out + 1] = { "More", go = "make", act = function(open) open.page = first + economy.PAGE <= #list and (open.page or 0) + 1 or 0 end }
      end
      out[#out + 1] = { "Back", go = "workshop", act = function(open) open.page = nil end }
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
  for _, m in ipairs(economy.WORKSHOP) do sig = sig .. (m.goes == "outpost" and o.modules[m[1]] and m[1]:sub(1, 2) or "") end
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

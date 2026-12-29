-- Survey contracts (contracts spec): the Survey's work, taken from the mission board in Harbour's concourse (F at the
-- board). Three are offered at a time, each a star within the drive's reach and a task there:
--   chart: set foot on a world of that star (the Exosuit on the ground there);
--   sample: take a sample there (economy.lua: F at a creature or a hazard).
-- Each has its star's tier (universe.tier: farther from Harbour, harsher worlds), and pays more the higher it is.
-- One is taken at a time. When its task is done the ship AI says so; back at the board it is handed in and paid in
-- credits, and new contracts are posted. The first one is the tutorial: the nearest star, to be charted, and the
-- journal (contracts.objective) leads the Commander through it step by step. Simulation state, kept in the story's.
local sim = require("fk.sim")
local chain = require("chain")
local S = require("strings").t
local bonus = require("bonus") -- (crews spec: the officers' bonuses)

local contracts = { OFFERS = 3, PAY = { chart = 150, sample = 240, marvel = 320 } }
contracts.TIER_PAY = 0.6 -- each tier above the first adds this share of the base pay
contracts.LOW = 9000 -- metres: a flying doll this low can send its dolls down to the ground and board them

local function state()
  local s = require("story").state()
  s.contracts = s.contracts or { done = 0 }
  return s.contracts
end
contracts.state = state

local function samples()
  local n = 0
  for _, v in pairs(require("economy").state().samples) do n = n + v end
  return n
end

-- The stars within the drive's reach of Harbour's star, nearest first (the same in every game of a seed).
local function stars()
  local universe, galaxy = require("universe"), require("fk.galaxy")
  local u = universe.state()
  local home = universe.star(u.sector, u.seed)
  local out = {}
  for _, s in ipairs(galaxy.near(home.position, universe.reach())) do
    if s.seed ~= home.seed and universe.tier(s) <= (contracts.licence and contracts.licence() or 5) then -- (yard.lua: the licences held)
      out[#out + 1] = { s = s, d = galaxy.distance(home.position, s.position) }
    end
  end
  local ground = {} -- (only stars with a world to come down on, unless none in reach has one)
  for _, e in ipairs(out) do if universe.welcoming(e.s) then ground[#ground + 1] = e end end
  if #ground > 0 then out = ground end
  table.sort(out, function(a, b) return a.d < b.d or a.d == b.d and a.s.seed < b.s.seed end)
  return out, home
end

-- The contracts on the board now: {{kind, seed, sector, name, pay, tutorial}}, made from the game's seed and how many
-- were handed in, so they are the same every time until one is.
function contracts.offers()
  local c = state()
  if c.offers then return c.offers end
  local list = stars()
  local out = {}
  if #list == 0 then c.offers = out return out end
  local rng = fk.rng("contracts", c.done)
  local marvel_stars = {} -- (stars within reach with a marvel on the ground of one of their worlds: marvels.lua)
  for _, e in ipairs(list) do
    local sys = require("gen.systems").generate(e.s)
    for b, body in ipairs(sys.bodies) do
      for _, id in ipairs(body.marvels or {}) do
        if require("marvels").by_id[id] and require("universe").landable(sys, b) and not e.marvel then e.marvel = { id = id, body = b, world = body.name:upper() } end
      end
    end
    if e.marvel then marvel_stars[#marvel_stars + 1] = e end
  end
  for i = 1, math.min(contracts.OFFERS, #list) do
    local pick = c.done == 0 and i == 1 and list[1] or list[rng:range(1, #list)]
    local kind = (c.done == 0 and i == 1 or rng:chance(0.5)) and "chart" or "sample"
    if i == 3 and c.done > 0 and #marvel_stars > 0 then pick, kind = marvel_stars[rng:range(1, #marvel_stars)], "marvel" end
    local tier = require("universe").tier(pick.s)
    out[i] = { kind = kind, seed = pick.s.seed, sector = { pick.s.sector[1], pick.s.sector[2], pick.s.sector[3] }, tier = tier,
      name = require("gen.systems").generate(pick.s).name:upper(), pay = math.floor(contracts.PAY[kind] * (1 + contracts.TIER_PAY * (tier - 1))
        * (contracts.pay_bonus and contracts.pay_bonus() or 1) * bonus.factor("pay")),
      marvel = kind == "marvel" and pick.marvel or nil, tutorial = c.done == 0 and i == 1 or nil }
  end
  c.offers = out
  return out
end

function contracts.active() return state().active end

-- Takes offer i.
function contracts.take(i)
  local c = state()
  local offer = not c.active and contracts.offers()[i]
  if not offer then return false end
  c.active, c.offers = offer, nil
  sim.emit("story", { text = S("contract.taken", S("contract." .. offer.kind, offer.name)) })
  return true
end

-- Hands the active contract in, if it is done: paid, and new contracts posted.
function contracts.hand_in()
  local c = state()
  if not (c.active and c.active.complete) then return false end
  local e = require("economy").state()
  e.credits = e.credits + c.active.pay
  sim.emit("story", { text = S("contract.paid", c.active.pay) })
  c.active, c.done, c.offers = nil, c.done + 1, nil
  return true
end

-- Each tick: whether the active contract's task is done.
function contracts.tick()
  local c = state()
  local a = c.active
  if not a or a.complete then return end
  local here = require("universe").state().seed == a.seed
  if not here then return end
  a.arrived = true
  if a.kind == "chart" and chain.on_foot() and chain.current().kind == "exosuit" then a.complete = true
  elseif a.kind == "sample" then
    a.base = a.base or samples()
    if samples() > a.base then a.complete = true end
  elseif a.kind == "marvel" then -- (its reward taken: marvels.lua, on the first walk into it)
    for k in pairs(require("sensors").state().marvels or {}) do
      if k:find("^" .. a.seed .. "/" .. a.marvel.body .. "[/#]") and k:sub(-#a.marvel.id) == a.marvel.id then a.complete = true end
    end
  end
  if a.complete then sim.emit("story", { text = S("contract.done") }) end
end

-- The journal's line (presentation): what to do next for the active contract, or for taking one. nil outside a story.
function contracts.objective()
  local c = state()
  local a = c.active
  local at = chain.current()
  local walking = chain.walking()
  local warning = contracts.warning()
  if warning then return warning end
  if not a then -- (up the chain to Harbour's board)
    if at.kind == "harbour" then return S("journal.board") end
    return (contracts.homeward():gsub("^DONE: ", S("journal.to_harbour") .. " "))
  end
  if a.complete then return contracts.homeward() end
  if not a.arrived then
    if walking and chain.walk_kind() == "jump_ship" then return S("journal.to_seat") end -- (aboard, docked or not)
    if at.kind == "harbour" then return S("journal.to_ship") end
    if at.kind ~= "jump_ship" then return S("journal.to_bridge") end
    return walking and S("journal.to_seat") or S("journal.jump", a.name)
  end
  if a.kind == "sample" and chain.on_foot() then return S("journal.sample") end
  if a.kind == "marvel" then
    local u = require("universe").state()
    if u.place ~= a.marvel.body then -- (its world first: from a bridge in orbit, with the chain up)
      return require("universe").can_survey() and S("journal.survey_world", a.marvel.world) or contracts.homeward_up(a.marvel.world)
    end
    if chain.on_foot() then return S("journal.marvel", require("marvels").by_id[a.marvel.id].name) end
  end
  return contracts.descent()
end

-- What comes before the contract: the suit running out of power in heat or cold, or a doll the thieves took (its
-- beacon is on the visor; reached on foot, F takes it back). nil when neither.
function contracts.warning()
  if chain.on_foot() then
    local p = chain.suit()
    local t = require("environment").at(p.x, p.z).temperature
    local power = require("survival").state().power
    if math.abs(t - 293) > 60 and power < 0.5 then return S("journal.heat", math.floor(t), math.floor(power * 100)) end
  end
  local dolls = require("dolls")
  for _, d in ipairs(chain.state().dolls) do
    if d.stolen and chain.here(d) then return S("journal.stolen", dolls.by_id[d.kind].name:upper()) end
  end
end

-- On the wrong world with the chain down: back up to a bridge in orbit to survey world.
function contracts.homeward_up(world)
  local line = contracts.homeward()
  return line:find("DOCK", 1, true) and S("journal.survey_world", world) or line:gsub("^DONE: ", S("journal.to_survey") .. " ")
end

-- The next step home with a done contract: up the chain, the jump home, docking, the board.
function contracts.homeward()
  local dolls = require("dolls")
  local c = chain.current()
  local harbour
  for _, d in ipairs(chain.state().dolls) do if d.kind == "harbour" then harbour = d end end
  if c.kind == "harbour" then return S("journal.hand_in") end
  if c.kind == "jump_ship" and not chain.walking() then
    local u = require("universe").state()
    if harbour and harbour.system == u.seed and not chain.here(harbour) then -- (at another of its system's worlds)
      return S("journal.home_world", require("universe").view().sys.bodies[harbour.world].name:upper())
    end
    return S(harbour and chain.here(harbour) and "journal.dock" or "journal.jump_home")
  end
  if chain.walking() then return S("journal.inside_up") end
  local up = chain.up()
  if up and chain.linked(c, chain.find(up)) then return S("journal.board_up", dolls.by_id[chain.find(up).kind].name:upper()) end
  if chain.TELEPORT[c.kind] then return S("journal.teleport") end
  local to = chain.autopilot_target()
  return S("journal.autopilot", to and dolls.by_id[chain.find(to).kind].name:upper() or "?")
end

-- The next step down the chain from where the Commander is (the journal's guide to the ground).
function contracts.descent()
  local dolls = require("dolls")
  if chain.walking() then return S("journal.inside") end
  if chain.on_foot() then return S("journal.chart") end
  local c, down = chain.current(), chain.down()
  local kind = chain.next_kind()
  local ctl = dolls.by_id[c.kind].controller
  local high = c.y - chain.ground(c.x, c.z)
  local onward = down and chain.find(down).kind or kind
  if ctl and ctl.kind == "flight" and high > contracts.LOW and onward and dolls.by_id[onward].place ~= "orbit" then
    return S("journal.descend", math.floor(high / 1000)) -- (what goes down from here must be near the ground first)
  end
  if down then return S("journal.board_down", dolls.by_id[chain.find(down).kind].name:upper()) end
  if kind then return S("journal.deploy", dolls.by_id[kind].name:upper()) end
  if c.kind == "jump_ship" then return S("journal.survey") end
  if dolls.by_id[c.kind].place == "orbit" then return S("journal.to_bridge") end
  return S("journal.chart")
end

-- Sets up the board's fixture (interior: "board" in Harbour's concourse) and the menu it opens.
function contracts.install()
  local dialogue = require("dialogue")
  chain.homeward = function() -- (no contract: to Harbour for one)
    local a = state().active
    return a and a.complete == true or not a and require("story").state().sibling ~= nil
  end
  chain.fixtures.board = {
    hint = function() return S("hint.board_menu") end,
    act = function() if not dialogue.open() then dialogue.menu("board", "board") end end,
  }
  dialogue.register("board", { start = {}, nodes = {
    board = {
      text = function()
        local a = contracts.active()
        if a then return S(a.complete and "board.done" or "board.active", S("contract." .. a.kind, a.name), a.pay) end
        return S("board.offers")
      end,
      options = function()
        local a, out = contracts.active(), {}
        if a then
          if a.complete then out[#out + 1] = { S("board.hand_in", a.pay), act = function() contracts.hand_in() end } end
        else
          for i, o in ipairs(contracts.offers()) do
            local tier = o.tier and S("board.tier", o.tier, S("risk." .. o.tier)) or "" -- (offers saved before tiers have none)
            out[#out + 1] = { S("contract." .. o.kind, o.name) .. ": " .. o.pay .. tier .. (o.tutorial and S("board.first") or ""), act = function() contracts.take(i) end }
          end
        end
        out[#out + 1] = { S("board.leave") }
        return out
      end },
  } })
end

return contracts

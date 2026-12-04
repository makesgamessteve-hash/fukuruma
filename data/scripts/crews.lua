-- crews spec, rosters (add-crews phase 2): every doll but the Exosuit and Harbour has a crew, made when the doll first
-- exists and kept in the simulation (saved with the game; saves from before crews get theirs on load).
--   Rosters are numbered per kind ("drop_ship#1", "space_station#3"): a deployed doll takes the lowest free one of its
--   kind and keeps it while it is out, so a doll recalled and sent out again has its crew back. Roster 1 of each kind
--   holds the written officers (crews/<kind>.lua); later ones generated officers in the same roles, of twelve
--   archetypes, giving half the bonus.
--   Everyone else is a person made from the world seed, the roster and their number (crews.person): the same every
--   time, so nobody is stored until play changes them (crews.change). Where their day puts them is a pure function of
--   the hour (crews.where).
local sim = require("fk.sim")
local chain = require("chain")
local bonus = require("bonus")

local crews = {}
local index, index_state -- (the bonuses' index, see source below)

crews.SIZE = { walker = 6, land_explorer = 48, drop_ship = 80, continental_explorer = 320, space_station = 1500, jump_ship = 12000 }
crews.PARTNERS = { space_station = 200, jump_ship = 1500 } -- families aboard (owner's choice): partners and children
crews.CHILDREN = { space_station = 300, jump_ship = 2500 }
crews.MESSES = { walker = 1, land_explorer = 1, drop_ship = 1, continental_explorer = 2, space_station = 3, jump_ship = 21 }
-- Where the off watch goes, by what the doll has (design §6b)
crews.PASTIMES = {
  walker = { "galley" }, land_explorer = { "lounge", "gym" }, drop_ship = { "bar", "gym", "rec room" },
  continental_explorer = { "bar", "gym", "court", "library", "quiet room" },
  space_station = { "bar", "court", "pool", "gym", "park", "cinema" },
  jump_ship = { "bar", "court", "pool", "gym", "park", "theatre", "arena" },
}
crews.ARCHETYPES = { "veteran", "joker", "rookie", "scholar", "worrier", "stoic", "romantic", "collector", "tinkerer",
  "homesick", "believer", "rival" }
-- The crew's jobs by department, with where they work ({title, workplace}); departments by share of the crew
crews.JOBS = {
  eng = { { "Engine fitter", "engine room" }, { "Rigger", "hangar" }, { "Electrician", "engine room" }, { "Air plant technician", "life support" } },
  ops = { { "Cook", "galley" }, { "Steward", "galley" }, { "Stores clerk", "cargo deck" }, { "Deckhand", "cargo deck" } },
  flight = { { "Shuttle pilot", "hangar" }, { "Flight technician", "hangar" } },
  science = { { "Lab technician", "lab" }, { "Survey analyst", "lab" }, { "Hydroponicist", "biotope" } },
  med = { { "Nurse", "med bay" }, { "Medic", "med bay" } },
  command = { { "Bridge rating", "bridge" } },
}
local DEPTS = { "eng", "eng", "eng", "ops", "ops", "ops", "ops", "flight", "science", "science", "med", "command" }
crews.CIVIL = { { "Teacher", "school" }, { "Café owner", "café" }, { "Gardener", "park" }, { "Trader", "market" },
  { "Doctor", "clinic" }, { "Artist", "workshop" } }
crews.HOUR = 3600

crews.written, crews.names, crews.archetypes = {}, require("crews.names"), require("crews.archetypes")
for kind in pairs(crews.SIZE) do crews.written[kind] = require("crews." .. kind) end

-- (kept on the chain's entity, and made when missing: saves from before crews load and get theirs)
function crews.state()
  local s = sim.get(chain.id, "crews")
  if not s then
    s = { rosters = {}, of = {} }
    sim.set(chain.id, "crews", s)
  end
  return s
end

local function name(rng, sex)
  local list = crews.names
  local t = list[rng:range(1, #list)]
  local family = rng:chance(0.25) and list[rng:range(1, #list)] or t
  local given = t[sex]
  return given[rng:range(1, #given)] .. " " .. family.family[rng:range(1, #family.family)]
end

-- A new roster: the written officers for the first of a kind, else generated ones in the same roles.
local function make(kind, n)
  local key = kind .. "#" .. n
  local officers = {}
  for i in ipairs(crews.written[kind]) do
    if n == 1 then
      officers[i] = { role = i, written = true, thread = 0 }
    else
      local rng = fk.rng("crew-officer", key, i)
      local sex = rng:chance(0.5) and "f" or "m"
      officers[i] = { role = i, seed = rng:int(), sex = sex, name = name(rng, sex), archetype = rng:range(1, #crews.ARCHETYPES), thread = 0 }
    end
  end
  return { kind = kind, n = n, officers = officers, changed = {} }
end

-- The roster key of doll d (giving it the lowest free roster of its kind if it has none), or nil for dolls without a
-- crew.
function crews.assign(d)
  if not crews.SIZE[d.kind] then return nil end
  local s = crews.state()
  if s.of[d.id] then return s.of[d.id] end
  local n = 1
  while s.rosters[d.kind .. "#" .. n] and s.rosters[d.kind .. "#" .. n].doll do n = n + 1 end
  local key = d.kind .. "#" .. n
  s.rosters[key] = s.rosters[key] or make(d.kind, n)
  s.rosters[key].doll, s.of[d.id] = d.id, key
  index_state = nil -- (the bonuses' index is out of date)
  return key
end

function crews.roster(d)
  local key = crews.assign(d)
  return key and crews.state().rosters[key], key
end

-- Each tick: dolls out in the chain have their crews; a doll gone back into a hold frees its roster.
function crews.tick()
  local s, present = crews.state(), {}
  for _, d in ipairs(chain.state().dolls) do
    if crews.assign(d) then present[d.id] = true end
  end
  for id, key in pairs(s.of) do
    if not present[id] then s.of[id], s.rosters[key].doll, index_state = nil, nil, nil end
  end
end

-- Officer j of a roster, resolved: {id, role, dept, name, line, bonus, text, look (look.describe's seed and options),
-- archetype, written, thread, watch}.
function crews.officer(r, j)
  local o, w = r.officers[j], crews.written[r.kind][r.officers[j].role]
  local p = { id = r.kind .. "#" .. r.n .. "/" .. j, index = j, role = w.role, dept = w.dept, bonus = w.bonus, written = o.written == true,
    thread = o.thread, choice = o.choice, watch = (j - 1) % 3 + 1, officer = true }
  p.text = w.text
  if o.written then
    p.name, p.line, p.look = w.name, w.line, { seed = fk.hash("written-officer", w.name), opts = w.look }
  else
    p.name, p.archetype = o.name, crews.ARCHETYPES[o.archetype]
    p.look = { seed = o.seed, opts = { sex = o.sex } }
  end
  return p
end

-- Doll d's officers, resolved (read only: rosters are given out by crews.tick, so drawing may ask).
function crews.officers(d)
  local s, out = sim.get(chain.id, "crews"), {}
  local slot = s and s.of[d.id]
  local r = slot and s.rosters[slot]
  for j in ipairs(r and r.officers or {}) do out[j] = crews.officer(r, j) end
  return out
end

-- How many people a roster's doll has aboard: the crew, then partners, then children.
function crews.count(kind) return crews.SIZE[kind] + (crews.PARTNERS[kind] or 0) + (crews.CHILDREN[kind] or 0) end

-- Person i (1..crews.count) of roster key: the officers first, then the rest of the crew, then families. {id, name,
-- sex, age, look (seed, opts), job, dept, workplace, cabin, mess, watch (1..3, crew only), pastimes, child, partner,
-- family (the crew member whose cabin it is)}, with what play changed laid over.
function crews.person(key, i)
  local r = crews.state().rosters[key]
  local kind = r.kind
  local size, partners = crews.SIZE[kind], crews.PARTNERS[kind] or 0
  local n_off = #r.officers
  local rng = fk.rng("crew-person", key, i)
  local places = crews.PASTIMES[kind]
  local p
  if i <= n_off then
    p = crews.officer(r, i)
    p.workplace, p.cabin = "bridge", i
  else
    local sex = rng:chance(0.5) and "f" or "m"
    p = { id = key .. "/" .. i, index = i, sex = sex, name = name(rng, sex) }
    if i <= size then -- the crew
      p.dept = DEPTS[rng:range(1, #DEPTS)]
      local job = crews.JOBS[p.dept][rng:range(1, #crews.JOBS[p.dept])]
      p.job, p.workplace, p.age, p.cabin, p.watch = job[1], job[2], rng:range(20, 64), i, rng:range(1, 3)
    elseif i <= size + partners then -- a partner: a civilian job, the family cabin of a crew member
      local job = crews.CIVIL[rng:range(1, #crews.CIVIL)]
      p.job, p.workplace, p.age, p.partner = job[1], job[2], rng:range(24, 62), true
      p.family = n_off + ((i - size - 1) * 7919) % (size - n_off) + 1 -- (a prime stride: each crew member one partner at most)
      p.cabin = p.family
    else -- a child of a partner's family
      local k = i - size - partners
      p.age, p.child = rng:range(5, 17), true
      p.family = n_off + (((k - 1) % partners) * 7919) % (size - n_off) + 1
      p.cabin, p.job, p.workplace = p.family, "Pupil", "school"
    end
    p.look = { seed = rng:int(), opts = { sex = sex, age = p.age } }
  end
  p.mess = (p.cabin - 1) % crews.MESSES[kind] + 1
  p.pastimes = { places[rng:range(1, #places)], places[rng:range(1, #places)] }
  for k, v in pairs(r.changed[i] or {}) do p[k] = v end
  return p
end

-- Records a change to person i of roster key (only changes are saved).
function crews.change(key, i, field, value)
  local r = crews.state().rosters[key]
  r.changed[i] = r.changed[i] or {}
  r.changed[i][field] = value
end

-- Where person p's day puts them at ship time t (seconds): {place = "work" | "mess" | "pastime" | "cabin" | "school"
-- | "playground", room, moving (in the first quarter hour: on the way there), since (hours there)}. The crew keep watches of eight hours
-- (officers two of them, their breaks staggered so the bridge is never empty); partners work days; children go to
-- school.
function crews.where(p, t)
  local hours = t / crews.HOUR
  local h = hours % 24
  local place, start, plan
  if p.child then
    start, plan = 0, { { 7, "cabin" }, { 8, "mess" }, { 14, "school" }, { 17, "playground" }, { 18, "mess" }, { 24, "cabin" } }
  elseif p.partner then
    start, plan = 0, { { 7, "cabin" }, { 8, "mess" }, { 12, "work" }, { 13, "mess" }, { 17, "work" }, { 18, "mess" }, { 21, "pastime" }, { 24, "cabin" } }
  elseif p.officer then
    start, plan = (p.watch - 1) * 8 + ((p.index - 1) % 4) * 0.5, { { 7.5, "work" }, { 8, "mess" }, { 16, "work" }, { 17, "mess" }, { 19, "pastime" }, { 24, "cabin" } }
  else
    start, plan = (p.watch - 1) * 8, { { 8, "work" }, { 9, "mess" }, { 13, "pastime" }, { 14, "mess" }, { 23, "cabin" }, { 24, "mess" } }
  end
  local d = (h - start) % 24
  local began = 0
  for _, seg in ipairs(plan) do
    if d < seg[1] then
      place = seg[2]
      break
    end
    began = seg[1]
  end
  local day = math.floor((hours - start) / 24)
  local room = ({ work = p.workplace, mess = "mess " .. (p.mess or 1), cabin = "cabin " .. (p.cabin or p.index), school = "school",
    playground = "playground", pastime = p.pastimes and p.pastimes[day % 2 + 1] })[place]
  return { place = place, room = room, moving = d - began < 0.25, since = d - began }
end

-- Ship time (seconds): the simulation's own, so the same in co-op and after a load; a game begins at 08:00.
crews.START = 8 * crews.HOUR
function crews.clock() return crews.START + sim.tick * sim.dt end

-- Officers' threads (crews spec): three steps each, the next ready once the Commander's deeds reach its count; the
-- last asks a choice (crews.choose): the officer's own bonus at 1.5 times, or their other payoff (close.give).
crews.THREAD_STEPS = 3
crews.THREAD = { 1, 3, 6 } -- deeds before each step
-- Deeds (simulation state, with the crews'): a recovery, a marvel, a raid turned away, the farthest tier reached.
function crews.deed(what, tier)
  if not (chain.id and sim.alive(chain.id)) then return end
  local s = crews.state()
  s.deeds = s.deeds or { tier = 1 }
  if what == "tier" then s.deeds.tier = math.max(s.deeds.tier, tier) else s.deeds[what] = (s.deeds[what] or 0) + 1 end
end
-- Contracts done, each new tier, each recovery, marvel and raid turned away.
function crews.deeds()
  local d = crews.state().deeds or { tier = 1 }
  return require("contracts").state().done + (d.tier - 1) + (d.recovered or 0) + (d.marvel or 0) + (d.raid_off or 0)
end
function crews.thread_ready(r, j)
  local o = r.officers[j]
  return o.thread < crews.THREAD_STEPS and crews.deeds() >= crews.THREAD[o.thread + 1]
end
-- Officer j of roster r's closing choice: {ask, keep, other, give, says, first?, first_says?} (theirs, or their
-- archetype's).
function crews.close(r, j)
  local o = r.officers[j]
  if o.written then return crews.written[r.kind][o.role].close end
  return crews.archetypes[crews.ARCHETYPES[o.archetype]].close
end
-- Settles the last step of the thread of officer j of roster r with choice k (1: their own bonus raised; 2: the other
-- payoff): one-offs paid now (a generated officer's credits halved).
function crews.choose(r, j, k)
  local o = r.officers[j]
  o.thread, o.choice = crews.THREAD_STEPS, k
  local give = k == 2 and crews.close(r, j).give or {}
  if give.credits then
    local e = require("economy").state()
    e.credits = e.credits + (o.written and give.credits or give.credits // 2)
  end
  if give.repairs then local y = require("yard").state() y.free = (y.free or 0) + give.repairs end
  crews.changed()
end
-- A roster changed in what the bonuses read (a thread's payoff): the index is made again.
function crews.changed() index_state = nil end

-- Where each officer of a doll kind sits on its bridge: {x, z, yaw} round the seat (dolls/bridges.lua), kept.
local stations = {}
function crews.stations(kind)
  if not stations[kind] then
    local c = require("dolls").by_id[kind].cockpit
    stations[kind] = c and select(3, require("dolls.cockpit").parts(c, kind)) or {}
  end
  return stations[kind]
end

-- What anyone else says about where they are (dialogue/crew.lua), by the place their day puts them in; {room}: its name.
crews.LINES = {
  work = { "Busy shift in the {room}. Busy is good.", "Don't mind me, I'm halfway through a job.", "The {room} runs itself. Mostly." },
  mess = { "Today's stew is yesterday's stew, improved.", "Grab a tray, the queue moves fast.", "Best part of the watch, this." },
  cabin = { "Off watch. Trying to sleep, honestly.", "Just writing home.", "Small cabin, good bunk. Can't complain." },
  pastime = { "Off watch at last. Join us?", "Don't tell my chief where I am.", "Needed this after the week we've had." },
  school = { "We're doing the stars today!", "Is it true you've been to other worlds?", "My teacher says the ship is older than my grandma." },
  playground = { "Watch this!", "Are you the Commander? Really?", "Tag! You're it." },
}

-- What the crews give (bonus.lua): every officer of the matching dolls whose bonus has key. Asked many times a tick,
-- so the officers' bonuses are indexed by key, again whenever a roster is given out or freed (or a game loaded).
local function indexed(s)
  if index_state == s then return index end
  index, index_state = {}, s
  for _, d in ipairs(chain.state().dolls) do
    local slot = s.of[d.id] -- (only rosters the simulation gave out: asking changes nothing)
    local r = slot and s.rosters[slot]
    for j, o in ipairs(r and r.officers or {}) do
      local done = o.thread >= crews.THREAD_STEPS
      local close = done and crews.close(r, j)
      -- (a thread's payoff: the officer's own bonus at 1.5 times, its first choice in place of that, or the other's)
      local own = crews.written[r.kind][o.role].bonus
      local raise = done and o.choice ~= 2 and not (close and close.first)
      local function add(key, v)
        index[key] = index[key] or {}
        local list = index[key]
        list[#list + 1] = { d.id, d.kind, v, o.written == true }
      end
      for key, v in pairs(own) do add(key, raise and (key == "rivals" and v * 1.5 or 1 + (v - 1) * 1.5) or v) end
      local extra = done and (o.choice == 2 and close.give.bonus or o.choice ~= 2 and close.first and close.first.bonus)
      for key, v in pairs(extra or {}) do add(key, v) end
    end
  end
  return index
end

local function source(key)
  local s = sim.get(chain.id, "crews")
  return s and indexed(s)[key]
end

function crews.install()
  bonus.source = source
  require("dialogue.crew").install()
end

return crews

-- Playtest bots (not part of the test suite: run with tools/bots/run.sh). A bot plays a story game from a new game
-- with the player's own commands only (sim.send: move, use, choose, board, deploy, recall, drive, autopilot,
-- teleport, jump, survey, scan, stun), reading the journal (contracts.objective, the search's objective) and the state
-- a player sees (the doll's screens, the sensor contacts, the maps). It records the milestones it reaches with their
-- game time, survival stats, and where and why it got stuck (no new milestone for STUCK game seconds).
-- The sandbox has no os/io: run.sh writes RUN below into a copy of this file, one process per run, and times it.
local RUN = 0 -- (run.sh: the run's index in RUNS; 0 runs a short smoke test)

local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local contracts = require("contracts")
local universe = require("universe")
local story = require("story")
local search = require("story.search")
local ending = require("story.ending")
local interior = require("interior")
local dialogue = require("dialogue")
local dolls = require("dolls")
local sensors = require("sensors")
local survival = require("survival")
local living = require("living")
local economy = require("economy")
local galaxy = require("fk.galaxy")

-- The runs: seed, strategy and randomness. Strategies:
--   follow:   the journal and nothing else (no needs, no tidying, no further contracts after the first)
--   careful:  eats, sleeps and heals when it can, goes back up on low air, recalls the dolls it leaves, stuns predators
--   rush:     the shortest way, no needs, never recalls
--   contracts: like careful, but takes a new contract at every visit to the board (cover and income)
-- pick: which offer to take ("first", "random"); site: which landing site to choose after a survey ("first", "random");
-- noise: 0..1, how often the bot dawdles or detours.
local RUNS = {
  { seed = 1, strategy = "follow", sibling = "castor", death = "clone", pick = "first", site = "first", noise = 0 },
  { seed = 2, strategy = "careful", sibling = "mira", death = "clone", pick = "first", site = "first", noise = 0.1 },
  { seed = 3, strategy = "rush", sibling = "castor", death = "clone", pick = "random", site = "random", noise = 0 },
  { seed = 4, strategy = "contracts", sibling = "mira", death = "clone", pick = "random", site = "first", noise = 0.1 },
  { seed = 5, strategy = "careful", sibling = "castor", death = "clone", pick = "random", site = "random", noise = 0.3 },
  { seed = 6, strategy = "follow", sibling = "mira", death = "legacy", pick = "first", site = "first", noise = 0 },
  { seed = 7, strategy = "rush", sibling = "mira", death = "clone", pick = "random", site = "random", noise = 0.2 },
  { seed = 8, strategy = "careful", sibling = "castor", death = "legacy", pick = "first", site = "random", noise = 0.1 },
  { seed = 9, strategy = "contracts", sibling = "castor", death = "clone", pick = "first", site = "random", noise = 0.2 },
  { seed = 10, strategy = "follow", sibling = "mira", death = "clone", pick = "random", site = "first", noise = 0.4 },
}

local HZ = 60
local BUDGET = 3 * 3600 * HZ -- ticks: three game hours at most
local STUCK = 30 * 60 * HZ   -- ticks without a new milestone: stuck
local RUN_SPEED = 6.3        -- the move command's speed with sprint held (main.lua game.RUN)

local function clock(tick)
  local s = tick // HZ
  return string.format("%d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
end

local function find_fixture(layout, name, kind)
  for _, f in ipairs(layout.fixtures) do
    if f[1] == name and (not kind or f.kind == kind) then return f end
  end
end

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- Bot ---------------------------------------------------------------------------------------------------------------

local Bot = {}
Bot.__index = Bot

function Bot.new(cfg)
  local b = setmetatable({ cfg = cfg, milestones = {}, order = {}, last_progress = 0, notes = {}, errors = {},
    counts = {}, deadends = {}, sent = {}, intent = "start", why = "", min_oxygen = 1, min_integrity = 1,
    max_hunger = 0, max_fatigue = 0, dawdle = 0 }, Bot)
  b.rng = fk.rng("playtest-bot", cfg.seed * 7919 + 13)
  b.needs = cfg.strategy == "careful" or cfg.strategy == "contracts"
  b.tidy = cfg.strategy == "careful" or cfg.strategy == "contracts"
  b.more_contracts = cfg.strategy == "contracts"
  b.shop = cfg.strategy == "contracts" -- (spends at the yard: licences, the drive, repairs)
  b.sinks = {}
  return b
end

function Bot:milestone(key, detail)
  if self.milestones[key] then return end
  self.milestones[key] = sim.tick
  self.order[#self.order + 1] = key
  self.last_progress = sim.tick
  print(string.format("BOT run=%d t=%s MILESTONE %s%s", self.cfg.run, clock(sim.tick), key, detail and (" | " .. detail) or ""))
end

function Bot:note(text) -- a one-off observation, printed once
  if self.notes[text] then return end
  self.notes[text] = sim.tick
  print(string.format("BOT run=%d t=%s NOTE %s", self.cfg.run, clock(sim.tick), text))
end

function Bot:count(name) self.counts[name] = (self.counts[name] or 0) + 1 end

-- Sends a command, but only when it differs from the last of its name (as main.lua's input does for move and drive).
function Bot:send(name, args, always)
  local key = name
  local text = ""
  for k, v in pairs(args or {}) do text = text .. k .. "=" .. tostring(v) .. ";" end
  if not always and self.sent[key] == text then return end
  self.sent[key] = text
  self.last_cmd = name .. "(" .. text .. ")"
  sim.send(name, args or {})
end

function Bot:press(name, args) -- a button: always sent
  self.last_cmd = name
  sim.send(name, args or {})
  self.sent.move, self.sent.drive = nil, nil
end

function Bot:stop_moving()
  self:send("move", { x = 0, z = 0, fx = 0, fz = 1 })
  self.path = nil
end

function Bot:listen()
  local function on(name, fn) sim.listen(name, fn) end
  on("bought", function() -- (the yard: which kind of sink; the state has already changed)
    local y = require("yard").state()
    local kind = y.licence ~= (self.seen_licence or 1) and "licence" or y.drive ~= (self.seen_drive or 0) and "drive" or "repair"
    self.seen_licence, self.seen_drive = y.licence, y.drive
    self.sinks[kind] = (self.sinks[kind] or 0) + 1
    print(string.format("BOT run=%d t=%s BOUGHT %s", self.cfg.run, clock(sim.tick), kind))
  end)
  on("death", function()
    self:count("forced_returns") -- (a death ends a trip on foot: not by choice)
    self.trip = nil
    self:count("deaths")
    local l = self.last_surv or {}
    print(string.format("BOT run=%d t=%s DEATH #%d while %s | last seen: oxygen=%.2f filter=%.2f power=%.2f integrity=%.2f dose=%.2f toxin=%.2f temp=%.0f breathable=%s hunger=%.2f fatigue=%.2f",
      self.cfg.run, clock(sim.tick), self.counts.deaths, self.intent or "?", l.oxygen or -1, l.filter or -1, l.power or -1, l.integrity or -1,
      l.dose or -1, l.toxin or -1, l.temperature or -1, tostring(l.breathable), l.hunger or -1, l.fatigue or -1))
  end)
  on("clone", function() self:count("clones") end)
  on("jump", function()
    self:count("jumps")
    self.surveyed_away = nil
    local v = universe.view()
    local b = v.place and v.sys.bodies[v.place]
    self.world_info = string.format("%s, world %s (%s), ground=%s", v.sys.name, tostring(v.place), b and b.class or "none",
      tostring(universe.ground() ~= nil))
    print(string.format("BOT run=%d t=%s ARRIVE %s", self.cfg.run, clock(sim.tick), self.world_info))
    if not universe.ground() then self:note("arrived at a world with no ground: " .. self.world_info) end
  end)
  on("survey_refused", function() self:count("survey_refused") end)
  on("hazard_stop", function(e) self:count("hazard_stops") self.hazard_stop = sim.tick end)
  on("too_steep", function() self:count("too_steep") self.too_steep = sim.tick end)
  on("theft", function() self:count("thefts") self:note("a doll was stolen") end)
  on("boarders", function() self:count("boarders") end)
  on("raid", function(e) self:count("raid_warnings") self.guarding = e.id end)
  on("raid_off", function() self:count("raids_turned_away") end)
  on("breach", function() self:count("breaches") end)
  on("sample", function() self:count("samples") end)
  on("marvel", function() self:count("marvels") end)
  on("sibling_log", function(e) self:milestone("search_log_" .. e.n) end)
  on("ending", function(e) self:milestone("ending_chosen", e.choice) end)
  on("story", function(e) if e.thread and e.thread ~= "the_search" then self:milestone("thread_" .. e.thread .. "_" .. sim.tick, e.text) end end)
  on("dock", function() self:milestone("docked_at_harbour_" .. (self.counts.docks or 0)) self:count("docks") end)
  on("arrived", function() self:count("autopilot_arrived") end)
end

-- What the journal says now (the two HUD lines).
function Bot:journal()
  local a = contracts.objective() or ""
  local b = search.objective()
  return b and (a .. " / " .. b) or a
end

-- Milestones from the state (polled).
function Bot:observe()
  local s, c = chain.state(), chain.current()
  local cs = contracts.state()
  local surv, liv = survival.state(), living.state()
  self.min_oxygen = math.min(self.min_oxygen, surv.oxygen)
  if chain.on_foot() then
    local p = chain.suit()
    local e = require("environment").at(p.x, p.z)
    self.last_surv = { oxygen = surv.oxygen, filter = surv.filter, power = surv.power, integrity = surv.integrity, dose = surv.dose,
      toxin = e.toxin, temperature = e.temperature, breathable = e.breathable, hunger = liv.hunger, fatigue = liv.fatigue }
  end
  if chain.on_foot() then -- (a trip on foot: it ends by choice unless the air ran out first)
    if not self.trip then self.trip = { min_oxygen = 1 } self:count("trips") end
    self.trip.min_oxygen = math.min(self.trip.min_oxygen, surv.oxygen)
  elseif self.trip then
    if self.trip.min_oxygen <= 0.02 then self:count("forced_returns") end
    self.trip = nil
  end
  self.min_integrity = math.min(self.min_integrity, surv.integrity)
  self.max_hunger = math.max(self.max_hunger, liv.hunger)
  self.max_fatigue = math.max(self.max_fatigue, liv.fatigue)
  local n = cs.done or 0
  if cs.active then
    self:milestone("contract_" .. (n + 1) .. "_taken", cs.active.kind .. " " .. cs.active.name)
    if cs.active.arrived then self:milestone("contract_" .. (n + 1) .. "_arrived") end
    if cs.active.complete then self:milestone("contract_" .. (n + 1) .. "_complete") end
  end
  if n > 0 then self:milestone("contract_" .. n .. "_handed_in", "credits " .. economy.state().credits) end
  if s.walk and s.walk.ride then self:milestone("tram_ride") end
  if s.walk and s.walk.docked == "jump_ship" then self:milestone("aboard_jump_ship") end
  if c.kind ~= "harbour" and c.kind ~= "exosuit" and not s.walk then self:milestone("seat_" .. c.kind) end
  if c.kind == "jump_ship" and not s.walk then self:milestone("launched") end
  if chain.on_foot() then self:milestone("on_foot") end
  local u = universe.state()
  if u.jumps > 0 then self:milestone("jump_" .. u.jumps, string.format("%X", u.seed)) end
  if (u.site or 1) > 1 then self:milestone("site_" .. u.site) end
  local samples = 0
  for _, v in pairs(economy.state().samples) do samples = samples + v end
  if samples > 0 then self:milestone("samples_" .. samples) end
  for k in pairs(sensors.state().marvels or {}) do self:milestone("marvel " .. k) end
  local pr = story.state().threads[search.id]
  if pr and pr.step > 1 then self:milestone("search_step_" .. (pr.step - 1) .. "_done") end
  if ending.ready() then self:milestone("search_over") end
  local doors = s.doors or {}
  if not doors["harbour/" .. interior.BRIDGE.name] then self:milestone("carving_open") end
end

-- Interior walking ---------------------------------------------------------------------------------------------------

local CELL, OFF = 0.5, 0.25 -- (cell centres off the 0.5 m lines the rooms' edges lie on)

-- A path (list of {x, z}) from (x, z) to a cell where fixture f is the nearest within reach, through free space
-- (A* on a 0.5 m grid, the doors as they are).
local function plan_walk(layout, open, docked, x, z, f, door)
  local function key(i, j) return i * 1000003 + j end
  local si, sj = math.floor((x - OFF) / CELL + 0.5), math.floor((z - OFF) / CELL + 0.5)
  local tx, tz = f[2], f[3]
  local function goal(px, pz)
    local g = interior.near(layout, px, pz, docked)
    if door then return g and g[1] == "door" and g.name == door end
    return g == f
  end
  local function free(px, pz) return interior.free(layout, px, pz, open) end
  local open_set, came, cost, pi, pj = {}, {}, {}, {}, {}
  local heap = {}
  local function push(item)
    heap[#heap + 1] = item
    local i = #heap
    while i > 1 do
      local p = i // 2
      if heap[p][1] <= heap[i][1] then break end
      heap[p], heap[i] = heap[i], heap[p]
      i = p
    end
  end
  local function pop()
    local top = heap[1]
    heap[1] = heap[#heap]
    heap[#heap] = nil
    local i = 1
    while true do
      local l, r, m = i * 2, i * 2 + 1, i
      if heap[l] and heap[l][1] < heap[m][1] then m = l end
      if heap[r] and heap[r][1] < heap[m][1] then m = r end
      if m == i then break end
      heap[m], heap[i] = heap[i], heap[m]
      i = m
    end
    return top
  end
  local function h(i, j)
    local dx, dz = i * CELL + OFF - tx, j * CELL + OFF - tz
    return math.max(0, math.sqrt(dx * dx + dz * dz) - 1.5)
  end
  local k0 = key(si, sj)
  cost[k0], pi[k0], pj[k0] = 0, si, sj
  push({ h(si, sj), si, sj })
  local expanded = 0
  while #heap > 0 and expanded < 400000 do
    local top = pop()
    local i, j = top[2], top[3]
    local k = key(i, j)
    if not open_set[k] then
      open_set[k] = true
      expanded = expanded + 1
      local px, pz = i * CELL + OFF, j * CELL + OFF
      if (expanded > 1 or free(px, pz)) and goal(px, pz) then
        local rev = {}
        while k do
          rev[#rev + 1] = { pi[k] * CELL + OFF, pj[k] * CELL + OFF }
          k = came[k]
        end
        local path = {}
        for n = #rev, 1, -1 do path[#path + 1] = rev[n] end
        path[1] = { x, z }
        return path, expanded
      end
      for di = -1, 1 do
        for dj = -1, 1 do
          if di ~= 0 or dj ~= 0 then
            local ni, nj = i + di, j + dj
            local nk = key(ni, nj)
            local nx, nz = ni * CELL + OFF, nj * CELL + OFF
            if not open_set[nk] and free(nx, nz) and free((px + nx) / 2, (pz + nz) / 2) then
              local c = cost[k] + ((di ~= 0 and dj ~= 0) and 1.4142 or 1)
              if not cost[nk] or c < cost[nk] then
                cost[nk], came[nk], pi[nk], pj[nk] = c, k, ni, nj
                push({ c + h(ni, nj), ni, nj })
              end
            end
          end
        end
      end
    end
  end
  return nil, expanded
end

-- Walks (as a human inside a doll) to fixture f (or door) and presses use there once. Returns true when used.
function Bot:walk_to(f, label, door, use)
  if not f then -- (no such fixture on this deck: nothing to walk to, and never "arrived" at nothing)
    self.why = "no " .. label .. " on this deck"
    self:stop_moving()
    return false
  end
  local s = chain.state()
  local w = s.walk
  local layout, kind = chain.walk_layout(w), chain.walk_kind(w)
  local open = chain.door_open(kind, w.deck)
  local near = interior.near(layout, w.x, w.z, w.docked ~= nil)
  local there = door and near and near[1] == "door" and near.name == door or (not door and near == f)
  self.intent = "walk to " .. label
  if there then
    self:stop_moving()
    if use ~= false then self:press("use") end
    return true
  end
  local target = label .. (w.deck or 1) .. (w.docked or "")
  if not self.path or self.path_target ~= target or (self.path_stuck or 0) > 90 then
    if self.no_path and self.no_path.target == target and sim.tick - self.no_path.tick < 600 then return false end
    local path, n = plan_walk(layout, open, w.docked ~= nil, w.x, w.z, f, door)
    if not path then self.no_path = { target = target, tick = sim.tick } end
    if not path then
      self.why = "no walkable path to " .. label .. " (A* expanded " .. n .. ")"
      self:note("no path inside " .. kind .. " to " .. label)
      self:stop_moving()
      return false
    end
    self.path, self.path_target, self.path_i, self.path_stuck = path, target, 2, 0
    self.last_pos = { w.x, w.z }
  end
  local p = self.path[self.path_i]
  while p and (p[1] - w.x) ^ 2 + (p[2] - w.z) ^ 2 < 0.04 do
    self.path_i = self.path_i + 1
    p = self.path[self.path_i]
  end
  if not p then self.path = nil return false end
  local dx, dz = p[1] - w.x, p[2] - w.z
  local d = math.sqrt(dx * dx + dz * dz)
  -- the move command's velocity is scaled by chain.WALK inside; keep the step short of the waypoint
  local speed = math.min(RUN_SPEED, d * HZ / chain.WALK / 2 + 0.5)
  self:send("move", { x = dx / d * speed, z = dz / d * speed, fx = dx / d, fz = dz / d })
  local moved = (w.x - self.last_pos[1]) ^ 2 + (w.z - self.last_pos[2]) ^ 2
  self.path_stuck = moved < 1e-6 and (self.path_stuck or 0) + 1 or 0
  self.last_pos = { w.x, w.z }
  return false
end

-- The cheapest thing the yard sells that the credits can buy now (a repair, a drive step, a licence), or nil.
function Bot:sink_price()
  local yard, e = require("yard"), economy.state()
  local y, best = yard.state(), nil
  local function offer(p) if p and p <= e.credits and (not best or p < best) then best = p end end
  for _, d in ipairs(yard.damaged()) do offer(yard.repair_price(d)) end
  offer(yard.DRIVE[y.drive + 1] and yard.cost(yard.DRIVE[y.drive + 1][1]))
  offer(yard.LICENCE[y.licence + 1] and yard.cost(yard.LICENCE[y.licence + 1]))
  return best
end

-- Walks to fixture name on deck n of the doll the Commander walks in: by the lift to that deck when on another.
function Bot:on_deck(w, name, n, label)
  local layout = chain.walk_layout(w)
  if (w.deck or 1) == n then return self:walk_to(find_fixture(layout, name), label) end
  local lift
  for _, f in ipairs(layout.fixtures) do if f[1] == "lift" and f.to == n then lift = f end end
  return self:walk_to(lift or find_fixture(layout, "lift"), "the lift to deck " .. n)
end

-- Strategy: where to go -----------------------------------------------------------------------------------------------

local function star_of(seed, sector) return universe.star(sector, seed) end

local function home_star()
  local u = universe.state()
  return universe.star(u.home_sector, u.home)
end

-- The next star on the way to target (within the drive's reach), a greedy search over the galaxy's stars.
local function next_hop(from, to)
  local reach = universe.reach() * 0.999
  if galaxy.distance(from.position, to.position) <= reach then return to end
  local seen, frontier = { [from.seed] = true }, { { s = from, d = galaxy.distance(from.position, to.position) } }
  local first = {}
  for _ = 1, 300 do
    table.sort(frontier, function(a, b) return a.d < b.d end)
    local cur = table.remove(frontier, 1)
    if not cur then return nil end
    for _, s in ipairs(galaxy.near(cur.s.position, reach)) do
      if not seen[s.seed] then
        seen[s.seed] = true
        first[s.seed] = first[cur.s.seed] or s
        if s.seed == to.seed or galaxy.distance(s.position, to.position) <= reach then return first[s.seed] end
        frontier[#frontier + 1] = { s = s, d = galaxy.distance(s.position, to.position) }
      end
    end
  end
  return nil
end

-- What the bot wants now: {system = seed, sector, why, task} where task is what to do in that system
-- ("contract", "station", "drop", "land", "walker", "suit") or "home" (dock, then the board or the carving).
function Bot:goal()
  local cs = contracts.state()
  local a = cs.active
  if a and not a.complete then return { seed = a.seed, sector = a.sector, task = "contract", why = "contract " .. a.kind } end
  local pr = story.state().threads[search.id]
  local step = pr and pr.step or 1
  local tasks = { nil, "arrive", "station", "drop", "land", "walker", "suit" }
  if a and a.complete and self.cfg.strategy ~= "rush" and self.cfg.strategy ~= "follow" then
    return { home = true, task = "home", why = "hand in" } -- (careful bots hand in first)
  end
  if tasks[step] and pr.star then
    return { seed = pr.star.seed, sector = pr.star.sector, task = tasks[step], why = "search step " .. step }
  end
  return { home = true, task = "home", why = (a and a.complete) and "hand in" or (ending.ready() and "the carving" or "board") }
end

-- Whether the Commander is low enough in the chain for the task here.
local LOW = {
  arrive = {}, station = { space_station = true },
  drop = { drop_ship = true, continental_explorer = true, land_explorer = true, walker = true, exosuit = true },
  land = { land_explorer = true, walker = true, exosuit = true },
}

-- The point on the ground the task leads to (from the sensor contacts), or nil.
function Bot:ground_target(task)
  local c = chain.current()
  local list = sensors.contacts(c.x, c.z)
  local a = contracts.active()
  if task == "contract" and a and a.kind == "marvel" then
    for _, k in ipairs(list) do
      if k.kind == "marvel_" .. a.marvel.id then return k.x, k.z, "marvel" end
    end
    return nil
  end
  if task == "contract" and a and a.kind == "sample" then
    for _, k in ipairs(list) do
      local def = sensors.HAZARDS[k.kind]
      if (k.kind == "vent" or k.kind == "grazer" or (k.kind == "gas_pocket" and self.cfg.strategy == "rush")) then
        local h -- (skip the ones already sampled: the bot remembers what it took)
        if not (self.sampled_at and self.sampled_at[k.id]) then return k.x, k.z, k.kind end
      end
    end
    return nil
  end
  if task == "walker" or task == "suit" then
    local pr = story.state().threads[search.id]
    for _, k in ipairs(list) do
      if k.kind == "sibling_walker" then return k.x, k.z, "walker" end
    end
    if pr and pr.walker and task == "suit" then return pr.walker[1] + search.SUIT, pr.walker[2], "suit" end
    return nil
  end
  return nil
end

-- Dolls --------------------------------------------------------------------------------------------------------------

local function high(d) return d.y - chain.ground(d.x, d.z) end

-- Drives the current doll towards (tx, tz): throttle and turn as the move keys give them; flying dolls hold height.
function Bot:drive_to(d, tx, tz, want_height)
  local dx, dz = tx - d.x, tz - d.z
  local flat = math.sqrt(dx * dx + dz * dz)
  local fx, fz = math.sin(d.yaw or 0), math.cos(d.yaw or 0)
  local ahead = flat > 1e-6 and (fx * dx + fz * dz) / flat or 1
  local left = flat > 1e-6 and (fz * dx - fx * dz) / flat or 0
  local turn = ahead < 0 and (left >= 0 and 1 or -1) or clamp(left * 4, -1, 1)
  -- (off course: slow right down so the turn circle is smaller than the distance; a fast doll would circle the target)
  local flying = dolls.by_id[d.kind].controller.kind == "flight"
  local throttle = ahead < 0.7 and (flying and 0 or 0.3) or ((flying and flat < 5000) and math.max(0.3, flat / 5000) or 1)
  if self.too_steep and sim.tick - self.too_steep < 180 then turn, throttle = (self.rng:chance(0.5) and 1 or -1), 0.6 end
  local lift = 0
  if want_height then lift = clamp((want_height - high(d)) / 1500, -1, 1) end
  turn = math.floor(turn * 10 + 0.5) / 10
  self:send("drive", { throttle = throttle, turn = turn, lift = lift })
end

function Bot:halt()
  self:send("drive", { throttle = 0, turn = 0, lift = 0 })
end

-- Goes down from the current (seated) doll: descend, board a child, or deploy one.
function Bot:go_down(c)
  local ctl = dolls.by_id[c.kind].controller
  local kind, down = chain.next_kind(), chain.down()
  local dd = down and chain.find(down)
  local onward = dd and dd.kind or kind
  if ctl and ctl.kind == "flight" and high(c) > contracts.LOW and onward and dolls.by_id[onward].place ~= "orbit" then
    self.intent, self.why = "descend " .. c.kind, "journal: descend first"
    self:send("drive", { throttle = 0, turn = 0, lift = -1 })
    return
  end
  if dd and chain.linked(c, dd) and not self.deadends[dd.id] then
    self.intent = "board down to " .. dd.kind
    self:halt()
    self:press("board", { id = dd.id })
    return
  end
  if dd and not chain.linked(c, dd) and not dd.stolen and ctl and (ctl.kind == "legged" or ctl.kind == "flight") and dolls.by_id[dd.kind].place == "ground" then
    -- the child stands too far off (the suit walked away, a doll left behind): drive over to it
    self.intent = "drive the " .. c.kind .. " over to its " .. dd.kind
    return self:drive_to(c, dd.x, dd.z, ctl.kind == "flight" and 2000 or nil)
  end
  if dd and not chain.linked(c, dd) and not self.deadends[dd.id] then
    self:note("journal says board " .. dd.kind .. " but it is not linked (too far / stolen)")
    self.deadends[dd.id] = true
  end
  if kind then
    self.intent = "deploy " .. kind
    self:halt()
    self:press("deploy", { kind = kind })
    return
  end
  self.intent, self.why = "dead end at " .. c.kind, "nothing to deploy and no reachable child"
  self.deadends[c.id] = true
  if not self.recovering then self:go_up(c) end -- (recovering a stolen parent: no way down, no way up)
end

-- Goes up from the current doll: board the parent if linked, else autopilot / walk towards it, or teleport.
function Bot:go_up(c)
  if chain.walking() then return end
  local up = chain.up()
  local p = up and chain.find(up)
  if p and p.stolen then self.recovering = p.id return self:recover(c, p) end
  if c.kind == "space_station" then
    local t = chain.teleport_target()
    if p and chain.linked(c, p) then self:press("board", { id = p.id }) self.intent = "board up to jump ship" return end
    if t then self:press("teleport", { id = t }) self.intent = "shuttle to jump ship" return end
  end
  if p and chain.linked(c, p) then
    self.intent = "board up to " .. p.kind
    self:halt()
    self.came_from = c.id
    self:press("board", { id = p.id })
    return
  end
  if c.kind == "exosuit" then
    if not p then self.why = "the suit has no parent here" return end
    self.intent = "walk back to the " .. p.kind
    return self:walk_outside(p.x, p.z)
  end
  if chain.TELEPORT[c.kind] and chain.teleport_target() then
    self:press("teleport", { id = chain.teleport_target() })
    return
  end
  local goal = chain.autopilot_target()
  local ctl = dolls.by_id[c.kind].controller
  if goal and ctl and ctl.kind ~= "fixed" and ctl.kind ~= "orbit" then
    self.intent = "autopilot to " .. chain.find(goal).kind
    if not c.auto then
      if self.hazard_stop and sim.tick - self.hazard_stop < 300 or self.too_steep and sim.tick - self.too_steep < 300 then
        -- the autopilot stopped: drive round it for a while by hand
        self:drive_to(c, chain.find(goal).x + 2000, chain.find(goal).z + 2000)
        return
      end
      self.sent.drive = nil
      local t = chain.find(goal)
      print(string.format("BOT run=%d t=%s AUTOPILOT %s -> %s #%d at (%.0f,%.0f,%.0f) from (%.0f,%.0f,%.0f)", self.cfg.run, clock(sim.tick),
        c.kind, t.kind, t.id, t.x, t.y, t.z, c.x, c.y, c.z))
      self:press("autopilot", { id = goal })
    end
    return
  end
  self.intent, self.why = "stuck going up from " .. c.kind, "no parent linked, no teleport, no autopilot"
end

-- A stolen doll (thieves.lua): its beacon shows where it is; reach it on foot and F. Seated: drive after it, then out
-- in the suit.
function Bot:recover(c, p)
  self:note("chasing a stolen " .. p.kind)
  if c.kind == "exosuit" then
    local w = c.parent and chain.find(c.parent)
    local far = (p.x - c.x) ^ 2 + (p.z - c.z) ^ 2 > 300 * 300
    if far and w and w ~= p and not w.stolen and chain.linked(c, w) then -- (too far to walk: drive after it in the Walker)
      self.intent = "back into the " .. w.kind .. " to chase the stolen " .. p.kind
      return self:press("board", { id = w.id })
    end
    self.intent = "on foot to the stolen " .. p.kind
    if (chain.use_hint() or ""):find("RECOVER", 1, true) then self:stop_moving() self:press("use") self:count("recovered") return end
    return self:walk_outside(p.x, p.z)
  end
  local dist = math.sqrt((p.x - c.x) ^ 2 + (p.z - c.z) ^ 2)
  local ctl = dolls.by_id[c.kind].controller
  local down = chain.down() and chain.find(chain.down())
  if down and down.kind == "exosuit" and not chain.linked(c, down) and (c.hold.exosuit or 0) == 0 then -- (the suit left far outside: into the hold first)
    self.intent = "recall the suit before the chase"
    return self:press("recall", { id = down.id })
  end
  if dist > 150 and ctl and ctl.kind ~= "orbit" and ctl.kind ~= "fixed" then
    self.intent = "drive after the stolen " .. p.kind
    return self:drive_to(c, p.x, p.z, ctl.kind == "flight" and 2000 or nil)
  end
  self.intent = "down to the suit to recover the " .. p.kind
  return self:go_down(c)
end

-- On foot outside: walk towards (tx, tz) with sprint, detouring when stuck.
function Bot:walk_outside(tx, tz)
  local p = chain.suit()
  local dx, dz = tx - p.x, tz - p.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 0.5 then self:stop_moving() return true end
  local ux, uz = dx / d, dz / d
  self.foot_hist = self.foot_hist or {}
  local h = self.foot_hist
  if not h.t or sim.tick - h.t > 300 then
    if h.t and (p.x - h.x) ^ 2 + (p.z - h.z) ^ 2 < 4 then h.detour = sim.tick + 240 h.dir = self.rng:chance(0.5) and 1 or -1 self:count("foot_detours") end
    h.t, h.x, h.z = sim.tick, p.x, p.z
  end
  if h.detour and sim.tick < h.detour then ux, uz = -uz * h.dir, ux * h.dir end
  local speed = d < 3 and RUN_SPEED * 0.4 or RUN_SPEED
  self:send("move", { x = math.floor(ux * speed * 100) / 100, z = math.floor(uz * speed * 100) / 100, fx = math.floor(ux * 1000) / 1000, fz = math.floor(uz * 1000) / 1000 })
  return false
end

-- The task in this system: go down far enough, and on the ground to what it needs.
function Bot:work_here(task)
  local c = chain.current()
  local a = contracts.active()
  local u = universe.state()
  -- a marvel contract: its world first, surveyed from orbit
  if task == "contract" and a and a.kind == "marvel" and u.place ~= a.marvel.body then
    if universe.can_survey() then
      self.intent = "survey " .. a.marvel.world
      self:press("survey", { place = a.marvel.body })
      return
    end
    self.intent = "up to orbit to survey"
    return self:go_up(c)
  end
  if LOW[task] and LOW[task][c.kind] then return true end -- (deep enough: the search step happens by itself)
  if task == "arrive" then return true end
  -- a world with no ground to stand on (a gas world): survey a landable one first (the journal does not say so)
  if not universe.ground() and task ~= "station" and universe.can_survey() and not self.surveyed_away then
    local sys = universe.view().sys
    for i = 1, #sys.bodies do
      if universe.landable(sys, i) then
        self:note("no ground here: surveying a landable world instead")
        self.surveyed_away = true
        self.intent = "survey a landable world"
        return self:press("survey", { place = i })
      end
    end
  end
  local tx, tz, what = nil, nil, nil
  if task == "contract" and a and a.kind ~= "chart" or task == "walker" or task == "suit" then tx, tz, what = self:ground_target(task) end
  if c.kind == "exosuit" then
    if task == "contract" and a and a.kind == "chart" then return true end
    if not tx then
      -- nothing on the sensors: ping, then head for the landing site, then wander
      if sim.tick - (self.last_scan or -1e9) > 600 then self:press("scan") self.last_scan = sim.tick end
      self.wander = self.wander or { x = 0, z = 0 }
      local p = chain.suit()
      if (p.x - self.wander.x) ^ 2 + (p.z - self.wander.z) ^ 2 < 400 then
        local ang = self.rng:float() * 2 * math.pi
        self.wander = { x = p.x + 300 * math.cos(ang), z = p.z + 300 * math.sin(ang) }
      end
      self.intent = "on foot: search the sensors for " .. (task == "contract" and a.kind or task)
      return self:walk_outside(self.wander.x, self.wander.z)
    end
    self.intent = "on foot to " .. what
    local p = chain.suit()
    local hint = chain.use_hint() or ""
    if hint:find("TAKE A SAMPLE", 1, true) then
      self:stop_moving()
      self:press("use")
      self.sampled_at = self.sampled_at or {}
      for _, k in ipairs(sensors.contacts(p.x, p.z)) do if k.dist < 5 then self.sampled_at[k.id] = true end end
      return
    end
    self:walk_outside(tx, tz)
    return
  end
  if chain.walking() then return end
  -- seated: move the doll towards the target when it is far, else go down
  local ctl = dolls.by_id[c.kind].controller
  if tx and ctl and ctl.kind ~= "orbit" and ctl.kind ~= "fixed" then
    -- what this doll deploys appears at a fixed offset from it (dolls/*.lua offset, in the world's axes): aim so
    -- that the next doll down lands near the target
    local nk = chain.next_kind()
    local o = nk and dolls.by_id[nk].place == "ground" and dolls.by_id[nk].offset or { 0, 0, 0 }
    if chain.down() then o = { 0, 0, 0 } end
    tx, tz = tx - o[1], tz - o[3]
    local dist = math.sqrt((tx - c.x) ^ 2 + (tz - c.z) ^ 2)
    local close = ({ drop_ship = 20000, continental_explorer = 1500, land_explorer = 800, walker = 60 })[c.kind] or 0
    self.drive_since = self.drive_since or {}
    self.drive_since[c.id] = self.drive_since[c.id] or sim.tick
    local patience = (ctl.kind == "flight" and 20 or 25) * 60 * HZ -- (then it goes down where it is)
    if sim.tick - self.drive_since[c.id] > patience then self:note("gave up driving the " .. c.kind .. " to the target (circling or blocked)") end
    if dist > close and not (c.kind == "drop_ship") and sim.tick - self.drive_since[c.id] <= patience then
      self.intent = "drive " .. c.kind .. " to " .. what .. string.format(" (%.1f km)", dist / 1000)
      self:drive_to(c, tx, tz, ctl.kind == "flight" and 2000 or nil)
      return
    end
  elseif not tx and c.kind == "continental_explorer" and task ~= "contract" or (not tx and c.kind == "continental_explorer" and a and a.kind ~= "chart") then
    -- nothing seen yet: fly to the landing site, where the sensors' world is (the map shows it)
    local dist = math.sqrt(c.x * c.x + c.z * c.z)
    if dist > 3000 then
      self.intent = string.format("fly the CE towards the landing site (%.1f km)", dist / 1000)
      self:drive_to(c, 0, 0, 2000)
      return
    end
  end
  self:go_down(c)
end

-- Dialogue: what to choose in the open menu.
function Bot:answer()
  local o = dialogue.open()
  local opts = dialogue.options()
  self.intent = "menu " .. o.tree .. "/" .. tostring(o.node)
  local pick = #opts -- (the last option leaves)
  if o.tree == "board" then
    local a = contracts.active()
    if a and a.complete then pick = 1
    else
      if not a and (contracts.state().done == 0 or self.more_contracts) and #opts > 1 then
        pick = self.cfg.pick == "random" and self.rng:range(1, #opts - 1) or 1
      end
      self.board_done = true
    end
  elseif o.tree == "yard" then -- (the first option that can be bought; the last leaves)
    for i = 1, #opts - 1 do
      if not opts[i][1]:find("too few", 1, true) then pick = i break end
    end
  elseif o.tree == "tram" then pick = 1 -- (the next stop)
  elseif o.tree == "sites" then
    if #opts > 1 then pick = self.cfg.site == "random" and self.rng:range(1, #opts - 1) or 1 end
  elseif o.tree == "ending" then
    pick = o.node == "meet" and (self.cfg.seed % 3) + 1 or 1
  end
  self:press("choose", { option = pick })
end

-- Needs (careful bots): eat, sleep, heal while walking aboard a doll that has the rooms.
function Bot:need_fixture()
  if not self.needs then return nil end
  local liv, surv = living.state(), survival.state()
  local w = chain.walking()
  local layout = chain.walk_layout(w)
  local want = liv.hunger > 0.6 and "eat" or liv.fatigue > 0.7 and "sleep" or (surv.integrity < 0.7 or surv.dose > 0.3) and "heal" or nil
  if not want or w.docked then return nil end
  if chain.current().kind == "harbour" then return nil end -- (passing through the concourse: no meals or beds there, and a plan across it takes minutes)
  local hint
  for _, f in ipairs(layout.fixtures) do
    if f[1] == want then return f, want end
  end
end

-- One decision.
function Bot:think()
  local s, c = chain.state(), chain.current()
  if survival.state().over then return "over" end
  if dialogue.open() then return self:answer() end
  local goal = self:goal()
  self.goal_text, self.why = goal.why, ""
  local w = s.walk
  -- walking inside a doll
  if w then
    if w.ride then self.intent = "on the tram" return end
    if w.lift then self.intent = "on the lift" return end
    local f, want = self:need_fixture()
    if f and not self.used_need then
      if self:walk_to(f, want) then self.used_need = sim.tick self:count(want) end
      return
    end
    if self.used_need and sim.tick - self.used_need > 120 then self.used_need = nil end
    local layout = chain.walk_layout(w)
    if c.kind == "harbour" and not w.docked then
      local carving = ending.ready() and not ending.chosen()
      local want_board = not self.board_done and (contracts.active() == nil and (contracts.state().done == 0 or self.more_contracts) or (contracts.active() and contracts.active().complete))
      if carving then
        local doors = s.doors or {}
        if doors["harbour/" .. interior.BRIDGE.name] then
          if w.z < -100 then
            local stops = {}
            for _, g in ipairs(layout.fixtures) do if g[1] == "tram" then stops[#stops + 1] = g end end
            return self:walk_to(stops[2], "tram (hangar stop)")
          end
          local door
          for _, r in ipairs(layout.rooms) do if r.name == interior.BRIDGE.name then door = r.door end end
          return self:walk_to({ "door", door.x, door.z }, "the carving", interior.BRIDGE.name)
        end
        return self:walk_to(find_fixture(layout, "throne"), "throne")
      end
      if self.shop and self:sink_price() and sim.tick - (self.shopped or -1e9) > 600 then
        local f = find_fixture(layout, "yard")
        if w.z < -100 then
          local stops = {}
          for _, g in ipairs(layout.fixtures) do if g[1] == "tram" then stops[#stops + 1] = g end end
          return self:walk_to(stops[2], "tram (hangar stop)")
        end
        if self:walk_to(f, "the yard desk") then self.shopped = sim.tick end
        return
      end
      if want_board then
        if w.z < -100 then
          local stops = {}
          for _, g in ipairs(layout.fixtures) do if g[1] == "tram" then stops[#stops + 1] = g end end
          return self:walk_to(stops[2], "tram (hangar stop)")
        end
        return self:walk_to(find_fixture(layout, "board"), "mission board")
      end
      if w.z > -100 then return self:walk_to(find_fixture(layout, "tram"), "tram (corridor stop)") end
      return self:walk_to(find_fixture(layout, "ramp", "jump_ship"), "Jump Ship boarding lift")
    end
    if c.kind == "harbour" and w.docked == "jump_ship" then
      local leave = (contracts.active() and contracts.active().complete) or (ending.ready() and not ending.chosen())
        or (not contracts.active() and (contracts.state().done == 0 or self.more_contracts) and not self.board_done)
      self.board_done = nil
      -- the exit is on the keel deck (1), the seat in the Crown (2): by the lift between them
      return self:on_deck(w, leave and "exit" or "seat", leave and 1 or 2, leave and "the lift down (exit)" or "the seat (launch)")
    end
    -- any other doll: back to the seat (deck 1)
    if w.deck and w.deck > 1 then
      return self:walk_to(find_fixture(layout, "lift"), "the lift up")
    end
    return self:walk_to(find_fixture(layout, "seat"), "the seat")
  end
  self.board_done = self.board_done and c.kind == "harbour" or nil
  local r = self.recovering and chain.find(self.recovering)
  if r and r.stolen and chain.here(r) then return self:recover(c, r) end
  self.recovering = nil
  local raid, g = require("thieves").state().raid, self.guarding and chain.find(self.guarding)
  if raid and g and raid.doll == g.id and c.kind == "exosuit" and not chain.state().walk then -- (a warning: back to it on foot)
    self.intent = "back to the " .. g.kind .. ": raiders coming"
    return self:walk_outside(g.x, g.z)
  end
  self.guarding = nil
  local ctl = dolls.by_id[c.kind].controller
  -- careful: stand up to eat or sleep in a doll that can feed the Commander (not while it flies itself)
  if self.needs and c.kind ~= "exosuit" and c.kind ~= "harbour" and not c.auto and (living.state().hunger > 0.6 or living.state().fatigue > 0.7)
    and (ctl == nil or ctl.kind ~= "flight" or high(c) < 20000) then
    local liv = living.state()
    if (liv.hunger > 0.6 and find_fixture(interior.layout(c.kind), "eat")) or (liv.fatigue > 0.7 and find_fixture(interior.layout(c.kind), "sleep")) then
      self:halt()
      self.intent = "stand up for a meal / sleep"
      self:press("use")
      return
    end
  end
  -- careful: low air, back up
  local sv = survival.state()
  if self.needs and chain.on_foot() and (sv.oxygen < 0.35 or sv.power < 0.4 or sv.integrity < 0.5) then
    self.intent = "low oxygen, power or integrity: back to the doll"
    return self:go_up(c)
  end
  if self.needs and c.kind == "walker" and not chain.walking() and (sv.oxygen < 0.95 or sv.power < 0.95) then
    self.intent = "seated: let the doll restore the suit"
    return self:halt()
  end
  if self.needs and chain.on_foot() then -- a predator close: stun it
    local p = chain.suit()
    for _, k in ipairs(sensors.contacts(p.x, p.z)) do
      if k.kind == "predator" and k.dist < 12 and sim.tick - (self.last_stun or -1e9) > 300 then
        self:press("stun") self.last_stun = sim.tick self:count("stuns") break
      end
    end
  end
  -- tidy: recall the doll just come up from
  if self.tidy and self.came_from and c.kind ~= "exosuit" then
    local d = chain.find(self.came_from)
    self.came_from = nil
    if d and d.parent == c.id then self:press("recall", { id = d.id }) self:count("recalls") return end
  end
  -- noise: dawdle now and then
  if self.cfg.noise > 0 and self.rng:chance(self.cfg.noise * 0.002) then self.dawdle = sim.tick + self.rng:range(60, 1800) end
  if self.dawdle > sim.tick then self.intent = "dawdling" self:halt() if chain.on_foot() then self:stop_moving() end return end

  local u = universe.state()
  if goal.home then
    if c.kind == "harbour" then return end
    local home = home_star()
    if u.seed ~= home.seed then
      if c.kind ~= "jump_ship" then self.intent = "up to the Jump Ship (to go home)" return self:go_up(c) end
      local hop = next_hop(star_of(u.seed, u.sector), home)
      if not hop then self.intent, self.why = "no route home", "next_hop failed" return end
      self.intent = "jump towards home"
      return self:press("jump", { seed = hop.seed, sector = { hop.sector[1], hop.sector[2], hop.sector[3] } })
    end
    if c.kind ~= "jump_ship" then self.intent = "up to the Jump Ship (home system)" return self:go_up(c) end
    local harbour = chain.find(c.parent)
    if harbour and chain.here(harbour) then self.intent = "dock" return self:press("board", { id = harbour.id }) end
    local place = harbour and harbour.world
    if place and universe.can_survey() and u.place ~= place then
      self.intent = "survey back to Harbour's world"
      return self:press("survey", { place = place })
    end
    self.intent, self.why = "home but cannot dock", "Harbour not here"
    return
  end
  -- a task in another system
  if u.seed ~= goal.seed then
    if c.kind ~= "jump_ship" then self.intent = "up to the Jump Ship (" .. goal.why .. ")" return self:go_up(c) end
    local hop = next_hop(star_of(u.seed, u.sector), star_of(goal.seed, goal.sector))
    if not hop then self.intent, self.why = "no route to " .. goal.why, "next_hop failed" return end
    self.intent = "jump (" .. goal.why .. ")"
    return self:press("jump", { seed = hop.seed, sector = { hop.sector[1], hop.sector[2], hop.sector[3] } })
  end
  local done = self:work_here(goal.task)
  if done == true and not chain.on_foot() and goal.task ~= "contract" then self.intent = "waiting for the story step" end
end

-- Runs ----------------------------------------------------------------------------------------------------------------

local function run(index, budget)
  local cfg = RUNS[index]
  cfg.run = index
  game.new_game({ sibling = cfg.sibling, seed = cfg.seed, death = cfg.death })
  sim.step(game)
  local bot = Bot.new(cfg)
  bot:listen()
  print(string.format("BOT run=%d START seed=%d strategy=%s sibling=%s death=%s pick=%s site=%s noise=%.1f",
    index, cfg.seed, cfg.strategy, cfg.sibling, cfg.death, cfg.pick, cfg.site, cfg.noise))
  local outcome, last_status = "budget", 0
  while sim.tick < budget do
    local walking = chain.state().walk
    local every = walking and 2 or chain.on_foot() and 6 or 10
    if sim.tick % every == 0 then
      bot:observe()
      if bot:think() == "over" then outcome = "legacy death: run over" break end
      local short = (bot.intent or ""):gsub(" %(.*%)", "")
      if short ~= bot.traced then
        bot.traced = short
        local c = chain.current()
        print(string.format("BOT run=%d t=%s DO %s | at=%s pos=(%.0f,%.0f) high=%.0f", index, clock(sim.tick), bot.intent, c.kind, c.x, c.z,
          c.y - chain.ground(c.x, c.z)))
      end
    end
    local ok, err = pcall(sim.step, game)
    if not ok then
      bot.errors[#bot.errors + 1] = tostring(err)
      print(string.format("BOT run=%d t=%s LUA ERROR %s | intent=%s cmd=%s", index, clock(sim.tick), tostring(err), bot.intent, tostring(bot.last_cmd)))
      outcome = "lua error"
      break
    end
    if ending.chosen() then bot:observe() outcome = "ending reached" break end
    if sim.tick - bot.last_progress > STUCK then outcome = "stuck" break end
    if sim.tick - last_status >= 10 * 60 * HZ then
      last_status = sim.tick
      local c = chain.current()
      print(string.format("BOT run=%d t=%s STATUS at=%s walk=%s intent=%s | journal=%s", index, clock(sim.tick), c.kind,
        tostring(chain.walking() ~= nil), bot.intent, bot:journal()))
    end
  end
  local function summary()
    local c, s = chain.current(), survival.state()
    local liv = living.state()
    local counts = {}
    for k, v in pairs(bot.counts) do counts[#counts + 1] = k .. "=" .. v end
    table.sort(counts)
    print(string.format("BOT run=%d END outcome=%s t=%s milestones=%d last=%s", index, outcome, clock(sim.tick), #bot.order,
      tostring(bot.order[#bot.order])))
    print(string.format("BOT run=%d END state at=%s walking=%s intent=%s why=%s last_cmd=%s", index, c.kind, tostring(chain.walking() ~= nil),
      bot.intent, bot.why, tostring(bot.last_cmd)))
    print(string.format("BOT run=%d END journal=%s", index, bot:journal()))
    print(string.format("BOT run=%d END hint=%s pos=(%.0f,%.0f,%.0f) high=%.0f place=%d jumps=%d", index, tostring(chain.use_hint()), c.x, c.y, c.z,
      c.y - chain.ground(c.x, c.z), universe.state().place, universe.state().jumps))
    print(string.format("BOT run=%d END survival deaths=%d min_oxygen=%.2f min_integrity=%.2f max_hunger=%.2f max_fatigue=%.2f credits=%d counts=%s",
      index, s.deaths, bot.min_oxygen, bot.min_integrity, bot.max_hunger, bot.max_fatigue, economy.state().credits, table.concat(counts, ",")))
  end
  local function checks() -- (docs/IMPROVEMENT_PLAN.md, phase F: what the loop promises)
    local m = bot.milestones
    local first = m.contract_1_taken and m.contract_1_handed_in and (m.contract_1_handed_in - m.contract_1_taken) / HZ / 60
    print(string.format("BOT run=%d CHECK first_contract minutes=%s limit=25 %s", index, first and string.format("%.1f", first) or "n/a",
      first and (first <= 25 and "ok" or "FAIL") or "n/a"))
    local trips, forced = bot.counts.trips or 0, bot.counts.forced_returns or 0
    print(string.format("BOT run=%d CHECK foot_trips trips=%d forced=%d %s", index, trips, forced,
      bot.needs and (forced == 0 and "ok" or "FAIL") or "n/a (this strategy does not manage its needs)"))
    local kinds, done = 0, contracts.state().done or 0
    for _ in pairs(bot.sinks) do kinds = kinds + 1 end
    -- two kinds bought by any contract count is two kinds by contract 15; only 15 contracts without them fail
    local verdict = not bot.shop and "n/a" or kinds >= 2 and "ok" or done >= 15 and "FAIL" or "n/a (fewer than 15 contracts)"
    print(string.format("BOT run=%d CHECK sinks kinds=%d contracts=%d %s", index, kinds, done, verdict))
  end
  summary()
  checks()
  if outcome == "lua error" then sim.step(game) end -- (again, unprotected: the runner prints the traceback if it fails the same way)
  game.story_start = nil
  return outcome
end

return {
  ["playthrough"] = function()
    if RUN == 0 then
      RUNS[0] = RUNS[1]
      run(0, 40 * 60 * HZ)
    else
      run(RUN, BUDGET)
    end
  end,
}

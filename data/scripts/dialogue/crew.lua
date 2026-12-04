-- crews spec, talking (add-crews phase 5): F at an officer at their station gives a report on their part of the doll in
-- numbers, small talk or the next step of their thread, or "carry on"; F at anyone else gives their name, their job, a
-- line about their day and where to find them later. The journal's crew page (from the codex) shows each doll's
-- officers: roles, bonuses and their threads' progress (the portraits are drawn by people/aboard.lua).
-- A talk is the dialogue's open talk ({tree = "crew", node, doll, officer | person}): simulation state.
local sim = require("fk.sim")
local chain = require("chain")
local crews = require("crews")
local dolls = require("dolls")
local S = require("strings").t

local crew = {}

-- The officer, or the person, a talk is with (resolved).
local function who(o)
  local d = chain.find(o.doll)
  if not d then return nil end
  if o.officer then return crews.officers(d)[o.officer], d end
  return crews.person(crews.state().of[d.id], o.person), d
end

local function surname(name) return (name:match("(%S+)$") or name):upper() end
crew.surname = surname

-- Officer o's lines: their own (written officers, crews/<kind>.lua), else their archetype's with their name, world
-- and doll filled in.
function crew.lines(o, d)
  local w = crews.written[d.kind][o.index] or {}
  if o.written then return w end
  local a = crews.archetypes[o.archetype] or crews.archetypes.veteran
  local world = require("sensors").state().world or "here"
  local function fill(s) return (s:gsub("{name}", o.name):gsub("{world}", tostring(world)):gsub("{doll}", dolls.by_id[d.kind].name)) end
  local out = { greet = fill(a.greet), small = {}, thread = {}, report = fill(a.report[o.index % #a.report + 1]) }
  for k, s in ipairs(a.small) do out.small[k] = fill(s) end
  for k, s in ipairs(a.thread) do out.thread[k] = fill(s) end
  return out
end

local function pct(x) return math.floor(math.max(0, math.min(1, x)) * 100 + 0.5) end

-- What each part of a doll reports, by the first of the officer's bonus keys (the numbers on their screens).
crew.REPORTS = {
  wear = function(d) return S("crew.report.wear", pct(1 - (d.wear or 0))) end,
  stores = function(d) return S("crew.report.stores", math.floor(d.stores or 0)) end,
  station_stores = function(d) return S("crew.report.racks", d.hold.space_station or 0) end,
  speed = function(d) return S("crew.report.speed", math.abs(d.speed or 0)) end,
  sensor_range = function() local n = 0 for _ in pairs(require("sensors").state().contacts) do n = n + 1 end return S("crew.report.contacts", n) end,
  jump_range = function() return S("crew.report.jump", require("universe").reach()) end,
  pay = function() return S("crew.report.contracts", require("contracts").state().done) end,
  reputation = function() return S("crew.report.credits", math.floor(require("economy").state().credits or 0)) end,
  research = function() local n = 0 for _ in pairs(require("research").state().done) do n = n + 1 end return S("crew.report.research", n) end,
  mend = function() return S("crew.report.suit", pct(require("survival").state().integrity)) end,
  rides = function() return S("crew.report.rides", require("dolls.jump_ship_interior").KEEL_LINE.top * require("bonus").factor("rides")) end,
}
for _, k in ipairs({ "low_speed", "autopilot", "drop_autopilot", "catch", "grade" }) do crew.REPORTS[k] = crew.REPORTS.speed end
for _, k in ipairs({ "contacts", "hazard_reach" }) do crew.REPORTS[k] = crew.REPORTS.sensor_range end
for k, v in pairs({ prices = "stores", rivals = "reputation", clone_rested = "mend", air = "wear" }) do crew.REPORTS[k] = crew.REPORTS[v] end

-- Officer o's report on doll d: their phrasing round the numbers.
function crew.report(o, d)
  local key = next(o.bonus)
  for k in pairs(o.bonus) do if k < key then key = k end end -- (the same key every time: the first by name)
  local numbers = (crew.REPORTS[key] or function() return S("crew.report.quiet") end)(d)
  local phrase = crew.lines(o, d).report or "%s"
  return string.format(phrase, numbers)
end

-- Where person p will be next at a meal: "the <room> on deck <n> at <hh>:00" (for "where to find them").
function crew.find_me(p, d)
  local t = crews.clock()
  local now = math.floor(t / crews.HOUR)
  for h = now + 1, now + 24 do
    local w = crews.where(p, h * crews.HOUR + 1)
    if w.place == "mess" then
      local at = require("people.aboard").target(d.kind, p, w)
      if at then return S("crew.find_me", at[2]:upper(), at[1], h % 24) end
    end
  end
  return S("crew.find_me_none")
end

crew.tree = {
  start = {},
  nodes = {
    start = {
      text = function(o)
        local p, d = who(o)
        return S("crew.greeting", p.role:upper(), p.name, crew.lines(p, d).greet or "")
      end,
      options = function(o)
        return {
          { S("crew.ask_report"), go = "report" },
          { S("crew.ask_how"), go = "chat", act = function(open) crew.chat(open) end },
          { S("crew.carry_on") },
        }
      end,
    },
    report = { text = function(o) local p, d = who(o) return S("crew.says_quote", surname(p.name), crew.report(p, d)) end,
      options = { { S("crew.ask_how"), go = "chat", act = function(open) crew.chat(open) end }, { S("crew.carry_on") } } },
    chat = { text = function(o) return o.line end, options = function(o)
      if not o.closing then return { { S("crew.ask_report"), go = "report" }, { S("crew.carry_on") } } end
      local _, d = who(o)
      local close = crew.closing(o.officer, d)
      local function settle(k) return function(open) crew.settle(open, k) end end
      return { { close.keep, go = "chat", act = settle(1) }, { close.other, go = "chat", act = settle(2) } }
    end },
    person = {
      text = function(o)
        local p, d = who(o)
        local w = crews.where(p, crews.clock())
        local line = crews.LINES[w.place] or crews.LINES.work
        local said = line[p.index % #line + 1]:gsub("{room}", (w.room or w.place):lower())
        return S("crew.person", p.name, (p.job or p.role or ""):upper(), said, crew.find_me(p, d))
      end,
      options = { { S("crew.carry_on") } },
    },
  },
}

-- "How are you?": the next step of the officer's thread when it is ready (simulation state: the roster's officer moves
-- on), else small talk, a line a day.
function crew.chat(open)
  local d = chain.find(open.doll)
  local r = crews.roster(d)
  local o = crews.officers(d)[open.officer]
  local lines = crew.lines(o, d)
  if crews.thread_ready(r, open.officer) then
    open.line = S("crew.says_quote", surname(o.name), lines.thread[o.thread + 1])
    if o.thread + 1 == crews.THREAD_STEPS then -- the last step: a choice (crews.choose), the thread done only once made
      local close = crew.closing(open.officer, d)
      open.closing = true
      open.line = open.line .. "\n" .. S("crew.says_quote", surname(o.name), close.ask) .. "\n"
        .. S("crew.close.options", close.first_says or S("crew.close.raise", o.text), close.says)
    else
      r.officers[open.officer].thread = o.thread + 1
      crews.changed()
    end
    sim.emit("crew_thread", { position = { d.x, d.y, d.z }, strength = 0.4, step = o.thread + 1, officer = o.id })
  else
    local small = lines.small or { "" }
    open.line = S("crew.says_quote", surname(o.name), small[math.floor(crews.clock() / 86400) % #small + 1])
  end
end

-- Officer j of doll d's closing choice, its {doll} and {world} filled in (an archetype's).
function crew.closing(j, d)
  local r = crews.roster(d)
  local c, o = crews.close(r, j), crews.officers(d)[j]
  local world = require("sensors").state().world or "here"
  local function fill(s) return (s:gsub("{name}", o.name):gsub("{world}", tostring(world)):gsub("{doll}", dolls.by_id[d.kind].name)) end
  local out = {}
  for k, v in pairs(c) do out[k] = type(v) == "string" and fill(v) or v end
  return out
end

-- The Commander's choice k at the last step of a thread (simulation state: crews.choose).
function crew.settle(open, k)
  local d = chain.find(open.doll)
  local o = crews.officers(d)[open.officer]
  local close = crew.closing(open.officer, d)
  crews.choose(crews.roster(d), open.officer, k)
  open.closing = nil
  local what = k == 2 and close.says or close.first_says or S("crew.close.raise", o.text)
  open.line = S("crew.close.chosen", surname(o.name), what)
  sim.emit("crew_choice", { position = { d.x, d.y, d.z }, strength = 0.6, officer = o.id, choice = k })
end

-- The journal's crew page: the dolls with crews (three a page), then a doll's officers (four a page).
local function crewed()
  local out = {}
  for _, d in ipairs(chain.state().dolls) do if crews.state().of[d.id] then out[#out + 1] = d end end
  return out
end
crew.page = {
  start = {},
  nodes = {
    dolls = {
      text = function() return S("crew.page.title") end,
      options = function(o)
        local list, out = crewed(), {}
        for k = o.page * 3 + 1, math.min(#list, o.page * 3 + 3) do
          local d = list[k]
          out[#out + 1] = { dolls.by_id[d.kind].name, go = "doll", act = function(open) open.doll, open.at = d.id, 0 end }
        end
        if #list > o.page * 3 + 3 then out[#out + 1] = { S("crew.page.more"), go = "dolls", act = function(open) open.page = open.page + 1 end }
        elseif o.page > 0 then out[#out + 1] = { S("crew.page.more"), go = "dolls", act = function(open) open.page = 0 end } end
        out[#out + 1] = { S("crew.page.done") }
        return out
      end,
    },
    doll = {
      text = function(o)
        local d = chain.find(o.doll)
        local lines = {}
        for k, p in ipairs(crews.officers(d)) do
          if k > o.at and k <= o.at + 4 then
            lines[#lines + 1] = S("crew.page.officer", surname(p.name), p.role:upper(), p.text:upper() .. (p.written and "" or S("crew.page.half")),
              p.thread, #(crew.lines(p, d).thread or {})) .. (p.choice and S("crew.page.chose", p.choice == 2 and crew.closing(k, d).says
              or crew.closing(k, d).first_says or S("crew.close.raise", p.text)):upper() or "")
          end
        end
        return dolls.by_id[d.kind].name:upper() .. ". " .. table.concat(lines, " ")
      end,
      options = function(o)
        local d = chain.find(o.doll)
        local out = {}
        if #crews.officers(d) > o.at + 4 then out[#out + 1] = { S("crew.page.more"), go = "doll", act = function(open) open.at = open.at + 4 end } end
        out[#out + 1] = { S("crew.page.back"), go = "dolls", act = function(open) open.at = 0 end }
        out[#out + 1] = { S("crew.page.done") }
        return out
      end,
    },
  },
}

-- The officer of doll d at a station within reach of (x, z) on its bridge layout, on watch: their number, or nil.
function crew.officer_near(d, layout, x, z)
  if not layout.seat or not crews.state().of[d.id] then return nil end
  local stations = crews.stations(d.kind)
  local t = crews.clock()
  for k, o in ipairs(crews.officers(d)) do
    local st = stations[k]
    if st and crews.where(o, t).place == "work" then
      local dx, dz = layout.seat[1] + st[1] - x, layout.seat[2] + st[2] - z
      if dx * dx + dz * dz < crew.REACH * crew.REACH then return k, dx * dx + dz * dz end
    end
  end
end
crew.REACH = 2.2 -- metres (an officer sits a desk's width away)
crew.FIXTURE_FIRST = 1 -- squared metres: a fixture this near has the hand before whoever the Commander faces

-- Whether person i of doll d is where the Commander on deck n could meet them now (their day puts them on that deck;
-- an officer off watch, at a meal or in their cabin, too).
function crew.here(d, i, n)
  local key = crews.state().of[d.id]
  if not key or math.type(i) ~= "integer" or i < 1 or i > crews.count(d.kind) then return false end
  local p = crews.person(key, i)
  local boarded = false
  for _, party in ipairs(require("thieves").state().parties or {}) do boarded = boarded or party.doll == d.id end
  local at = require("people.aboard").target(d.kind, p, crews.where(p, crews.clock()), boarded)
  return at ~= nil and at[1] == (n or 1)
end

-- Whether one of the rooms' fixtures (the seat, a door, a lift) is nearer the Commander than d2 (squared metres): it
-- has the hand first.
local function fixture_first(w, d2)
  local f = require("interior").near(chain.walk_layout(w), w.x, w.z, w.docked ~= nil)
  return f ~= nil and (f[2] - w.x) ^ 2 + (f[3] - w.z) ^ 2 < d2
end

crew.pointed = nil -- presentation: {doll, person, name} of whom the Commander faces (main.lua), for the hint only

-- Draws the portraits of an open crew talk (the one talked to) or crew page (the page's officers) over the talk's
-- panel (dialogue.draw's), presentation only. cache: people/aboard.lua's.
function crew.draw_portraits(cache, w, h)
  local o = require("dialogue").open()
  if not o then return 0 end
  local list, d = {}, chain.find(o.doll or -1)
  if o.tree == "crew" and d then list[1] = (who(o))
  elseif o.tree == "crew_page" and o.node == "doll" and d then
    for k, p in ipairs(crews.officers(d)) do if k > o.at and k <= o.at + 4 then list[#list + 1] = p end end
  end
  local aboard = require("people.aboard")
  local x0, y = math.floor(w / 2 - 27 * 8), math.floor(h * 0.55) - 6 - 52
  for k, p in ipairs(list) do aboard.portrait(cache, d, p, x0 + (k - 1) * 52, y) end
  return #list
end

function crew.install()
  local dialogue = require("dialogue")
  dialogue.register("crew", crew.tree)
  dialogue.register("crew_page", crew.page)
  chain.walk_hands[#chain.walk_hands + 1] = {
    hint = function(w)
      local d = chain.find(w.doll)
      if w.docked or dialogue.open() then return nil end
      local k, d2 = crew.officer_near(d, chain.walk_layout(w), w.x, w.z)
      if k and not fixture_first(w, d2) then return S("crew.hint_talk", crews.officers(d)[k].name:upper()) end
      local p = crew.pointed
      return p and p.doll == d.id and not fixture_first(w, crew.FIXTURE_FIRST) and S("crew.hint_talk", p.name:upper()) or nil
    end,
    act = function(w, args)
      local d = chain.find(w.doll)
      if w.docked or dialogue.open() then return false end
      local k, d2 = crew.officer_near(d, chain.walk_layout(w), w.x, w.z)
      if k and fixture_first(w, d2) then k = nil end
      local open
      if k then open = { tree = "crew", node = "start", doll = d.id, officer = k }
      elseif args and args.person and not fixture_first(w, crew.FIXTURE_FIRST) and crew.here(d, args.person, w.deck) then
        local officer = args.person <= #crews.officers(d) -- (the officers are a roster's first people)
        open = { tree = "crew", node = officer and "start" or "person", doll = d.id, person = not officer and args.person or nil,
          officer = officer and args.person or nil }
      else return false end
      dialogue.state().open = open
      sim.emit("talk", { position = { d.x, d.y, d.z }, strength = 0.3 })
      return true
    end,
  }
end

return crew

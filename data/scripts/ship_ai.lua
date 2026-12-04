-- The ship AI's voice (doll-chain presentation): a line of text at the bottom of the view for what the chain does,
-- for a few seconds. Presentation only: it listens to simulation events and never changes them.
local dolls = require("dolls")

local ship_ai = { SHOW = 4 }

local S = require("strings").t

local function name(kind) return dolls.by_id[kind] and dolls.by_id[kind].name:upper() or S("ship.unknown") end

-- What fills in each event's line (strings/en.lua: "ship.<event>"); events without one have no arguments.
local ARGS = {
  deploy = function(d) return name(d.kind) end, recall = function(d) return name(d.kind) end,
  board = function(d) return name(d.kind) end, teleport = function(d) return name(d.kind) end,
  autopilot = function(_, other) return other and name(other) or S("ship.target") end,
  arrived = function(_, other) return other and name(other) or S("ship.target") end,
  hazard_stop = function(d) return ((d.hazard or S("ship.hazard")):upper():gsub("_", " ")) end,
  too_steep = function(d) return name(d.kind) end,
  breach = function(d) return math.floor((d.integrity or 0) * 100 + 0.5) end,
  collapse = function(d) return name(d.kind) end, theft = function(d) return name(d.kind), d.share or 0 end,
  raid = function(d) return name(d.kind) end, raid_off = function(d) return name(d.kind) end,
  looted = function(d) return d.share or 0 end, bought = function(d) return d.what or "" end,
  recovered = function(d) return name(d.kind) end, boarders = function(d) return name(d.kind) end,
  researched = function(d) return d.name or S("ship.project") end,
  hail = function(d) return (d.attitude or "neutral"):upper() end,
  ransacked = function(d) return (d.room or S("ship.unknown")):upper() end,
}

-- The line for an event, or nil. target(id): the kind of the doll with that ID (or nil).
function ship_ai.line(event, data, target)
  if event == "story" then return data.text end -- (story.lua writes its own lines)
  local other = data.id and target(data.id)
  local key = "ship." .. event
  if S(key) == key then return nil end
  if ARGS[event] then return S(key, ARGS[event](data, other)) end
  return S(key)
end

-- Who reports each event in the ship AI's place (crews spec): the first of these roles aboard the doll the Commander is
-- in, else the ship AI.
local FLIGHT, LOOKOUT = { "Pilot", "Helm", "Driver", "Traffic control", "Co-pilot" }, { "Sensors", "Navigator", "Co-pilot" }
local ENGINES, WATCH = { "Chief engineer", "Engineer", "Flight engineer", "Engineering" }, { "First officer", "Operations", "Station chief", "Loadmaster" }
local BAYS, LOG = { "Rack master", "Loadmaster", "Flight control", "Traffic control" }, { "First officer", "Station chief" }
ship_ai.ROLES = { autopilot = FLIGHT, arrived = FLIGHT, hazard_stop = LOOKOUT, alerted = LOOKOUT, noticed = LOOKOUT, breach = ENGINES,
  collapse = ENGINES, boarders = WATCH, theft = WATCH, raid = WATCH, raid_off = WATCH, sealed = WATCH, unsealed = WATCH, repelled = WATCH, ransacked = WATCH, looted = WATCH,
  deploy = BAYS, recall = BAYS, dock = BAYS, story = LOG }

-- The officer who reports event, and their doll (nil: the ship AI speaks).
function ship_ai.reporter(event)
  local roles, chain = ship_ai.ROLES[event], require("chain")
  local walk = chain.walking()
  local d = walk and chain.find(walk.doll) or chain.current()
  if not (roles and d) then return nil end
  local list = require("crews").officers(d)
  for _, role in ipairs(roles) do
    for _, o in ipairs(list) do if o.role == role then return o, d end end
  end
end

-- Listens to the chain's events. state: {text, until}; now(): presentation time; target(id): a doll's kind.
function ship_ai.listen(sim, state, now, target)
  for _, event in ipairs({ "deploy", "recall", "board", "teleport", "autopilot", "arrived", "hazard_stop", "too_steep", "alerted", "breach", "clone", "collapse", "noticed", "theft", "bought", "raid", "raid_off", "unsealed",
    "recovered", "boarders", "sealed", "repelled", "looted", "artifact", "guardian", "researched", "outpost",
    "repaired", "story", "rival", "hail", "rival_gift", "ransacked", "dock" }) do
    sim.listen(event, function(data)
      state.text, state["until"] = ship_ai.line(event, data or {}, target), now() + ship_ai.SHOW
      state.who, state.doll = ship_ai.reporter(event)
    end)
  end
end

-- Draws the current line, if any, centred near the bottom (8 pixels a letter). Returns whether it drew.
function ship_ai.draw(state, now, w, h)
  if not state.text or now > state["until"] then return false end
  local lines, fit = {}, math.max(20, math.floor(w / 8) - 2) -- words wrapped to the width (8 pixels a letter)
  local o = state.who
  local prefix = o and S("crew.report_prefix", o.role:upper(), require("dialogue.crew").surname(o.name)) or S("ship.prefix")
  for word in (prefix .. state.text):gmatch("%S+") do
    if #lines == 0 or #lines[#lines] + 1 + #word > fit then lines[#lines + 1] = word
    else lines[#lines] = lines[#lines] .. " " .. word end
  end
  for i, line in ipairs(lines) do
    fk.gfx.text(math.floor(w / 2 - #line * 4), h - 34 + (i - 1) * 10, line, require("fk.ui").COLORS.accent) -- (down: the hint is above)
  end
  if o then -- (their portrait, beside the line)
    state.cache = state.cache or {}
    require("people.aboard").portrait(state.cache, state.doll, o, math.max(4, math.floor(w / 2 - #lines[1] * 4) - 52), h - 34 - 50)
  end
  return true
end

return ship_ai

-- The teleport menu, for testing (F2): every doll out in this system, then its decks (those numbered and those its
-- lifts reach), then the places on a deck: its seat, tram stops, lifts and rooms. Choosing one puts the Commander
-- there on foot; "Controls" sits them at the doll's controls, the Exosuit puts them out on foot beside it. A menu
-- (the dialogue's open talk {tree = "teleport", node, doll, deck, page}): simulation state, so the move is a command.
local sim = require("fk.sim")
local chain = require("chain")
local interior = require("interior")
local dolls = require("dolls")

local teleport = {}
teleport.PAGE = 7 -- (keys 1 to 9: seven entries, "more" and "back")

local function label(kind) return dolls.by_id[kind].name or kind end

-- The decks of doll kind: 1 to interior.decks, and every deck a lift reaches from those, in order.
function teleport.decks(kind)
  local seen, out, queue = {}, {}, {}
  for n = 1, interior.decks(kind) do queue[#queue + 1] = n end
  local i = 1
  while queue[i] do
    local n = queue[i]
    i = i + 1
    if not seen[n] then
      seen[n] = true
      out[#out + 1] = n
      for _, f in ipairs(interior.deck(kind, n).fixtures) do
        if f[1] == "lift" and f.to and not seen[f.to] then queue[#queue + 1] = f.to end
      end
    end
  end
  table.sort(out)
  return out
end

-- The places on deck n of doll kind: {{label, x, z}}, each name once.
function teleport.places(kind, n)
  local l, out, seen = interior.deck(kind, n), {}, {}
  local function open() return true end
  local function add(name, x, z) -- (beside the fixture or door: the nearest free floor)
    if seen[name] then return end
    for r = 1.5, 6, 1.5 do
      for _, o in ipairs({ { 0, r }, { 0, -r }, { r, 0 }, { -r, 0 }, { r, r }, { -r, -r }, { r, -r }, { -r, r } }) do
        if interior.free(l, x + o[1], z + o[2], open) then seen[name], out[#out + 1] = true, { name, x + o[1], z + o[2] } return end
      end
    end
  end
  for _, f in ipairs(l.fixtures) do
    if f[1] == "seat" then add("Seat", f[2], f[3])
    elseif f[1] == "tram" then add("Tram: " .. f.stop .. (f.line and f.line ~= "keel" and " (" .. f.line .. ")" or ""), f[2], f[3])
    elseif f[1] == "lift" and f.to then add("Lift to " .. (interior.deck(kind, f.to).name or "deck " .. f.to), f[2], f[3])
    elseif f[1] == "ramp" then add("Boarding lift: " .. label(f.kind), f[2], f[3])
    end
  end
  for _, r in ipairs(l.rooms) do
    if r.door then add((r.name:gsub("^%l", string.upper)), r.door.x + (r.side or 0) * 1.5, r.door.z) end
  end
  return out
end

-- Puts the Commander on foot on deck n of doll d at (x, z), or at its controls (n nil).
function teleport.go(d, n, x, z)
  local s = chain.state()
  if d.kind == "exosuit" then s.at, s.walk = d.id, nil return end
  s.at = d.id
  s.walk = n and { doll = d.id, x = x, z = z, deck = n > 1 and n or nil } or nil
end

-- The Jump Ship docked at Harbour and the Commander in its concourse (for the tests that begin there).
function teleport.harbour()
  local ship, harbour
  for _, d in ipairs(chain.state().dolls) do
    if d.kind == "jump_ship" then ship = d elseif d.kind == "harbour" then harbour = d end
  end
  chain.dock(ship, harbour)
  local at = interior.layout("harbour").concourse
  teleport.go(harbour, 1, at[1], at[2])
end

local function dolls_here()
  local out = {}
  for _, d in ipairs(chain.state().dolls) do
    if chain.here(d) and not d.stolen then out[#out + 1] = d end
  end
  return out
end

-- A page of a list: its options, then "more" (round to the first page) and "back" (go: where back leads).
local function page(open, list, make, back)
  local out, first = {}, (open.page or 0) * teleport.PAGE + 1
  for i = first, math.min(#list, first + teleport.PAGE - 1) do out[#out + 1] = make(list[i]) end
  if #list > teleport.PAGE then
    out[#out + 1] = { "More", go = open.node, act = function(o) o.page = first + teleport.PAGE <= #list and (o.page or 0) + 1 or 0 end }
  end
  out[#out + 1] = { back and "Back" or "Close", go = back, act = function(o) o.page = 0 end }
  return out
end

teleport.tree = { nodes = {
  dolls = {
    text = function() return "TELEPORT (TESTING). WHICH DOLL?" end,
    options = function(open)
      return page(open, dolls_here(), function(d)
        return { label(d.kind) .. " #" .. d.id, go = d.kind ~= "exosuit" and "decks" or nil,
          act = function(o) if d.kind == "exosuit" then teleport.go(d) else o.doll, o.page = d.id, 0 end end }
      end)
    end },
  decks = {
    text = function(open) return "TELEPORT. " .. label(chain.find(open.doll).kind):upper() .. ": WHICH DECK?" end,
    options = function(open)
      local d = chain.find(open.doll)
      local list = { "controls" }
      for _, n in ipairs(teleport.decks(d.kind)) do list[#list + 1] = n end
      return page(open, list, function(n)
        if n == "controls" then return { "Controls", act = function() teleport.go(d) end } end
        return { (interior.deck(d.kind, n).name or "deck") .. " (" .. n .. ")", go = "places", act = function(o) o.deck, o.page = n, 0 end }
      end, "dolls")
    end },
  places = {
    text = function(open) return "TELEPORT. " .. (interior.deck(chain.find(open.doll).kind, open.deck).name or ""):upper() .. ": WHERE?" end,
    options = function(open)
      local d = chain.find(open.doll)
      return page(open, teleport.places(d.kind, open.deck), function(p)
        return { p[1], act = function(o) teleport.go(d, o.deck, p[2], p[3]) end }
      end, "decks")
    end },
} }

function teleport.install()
  require("dialogue").register("teleport", teleport.tree)
  sim.on("teleport_menu", function() if not require("dialogue").open() then require("dialogue").menu("teleport", "dolls") end end)
end

return teleport

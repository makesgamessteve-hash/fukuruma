-- Thieves and boarding parties (thieves-and-boarding spec). Each world's thieves (factions.lua) go only for a doll left
-- unattended on the ground (nobody aboard, the Commander far away). The longer it is left and the farther out the star
-- (its tier), the likelier a raid; the raiders show on the sensors a minute before they reach it, with a warning, and
-- turn away if the Commander gets back to it or recalls it first. When they reach it:
--   a theft: the doll is driven a few kilometres towards their hideout and parked there, and a share of the stock
--   (goods and samples) goes with them. A stolen doll cannot be boarded; its beacon still shows where it is (a marker
--   and a screen line), and the Commander recovers it by reaching it on foot (F);
--   a boarding party: thieves come aboard through its hangar (or its door) and walk its corridor to the cargo deck,
--   where they loot that same share. Sealed sectors (all doors shut: the seal command, before leaving) stop them, and
--   after a while they give up; a sealed doll is always boarded, never driven off. Sealing costs upkeep (living.lua).
local sim = require("fk.sim")
local dolls = require("dolls")
local chain = require("chain")
local sensors = require("sensors")
local interior = require("interior")

local thieves = {}

thieves.CHECK = 600            -- ticks between raid checks
thieves.RATE = { 0.05, 0.08, 0.12, 0.16, 0.22 } -- chance of a raid a minute on a doll left alone, by the star's tier
thieves.ALONE = 300            -- seconds left alone before that chance is full (it grows to it)
thieves.WARNING = 60           -- seconds the raiders are on the sensors before they reach the doll
thieves.APPROACH = 600         -- metres out they are first seen
thieves.UNATTENDED = 200       -- metres between the Commander and a doll left alone
thieves.DRIVE = { 2000, 6000 } -- metres a stolen doll is driven before it is parked
thieves.TAKE = { 0.3, 0.6 }    -- share of each good and sample a theft or a looting takes
thieves.SPEED = 14             -- m/s a stolen doll is driven at
thieves.RECOVER = 40           -- metres to reach a stolen doll on foot
thieves.WALK = 1.4             -- m/s boarders walk
thieves.PATIENCE = 60          -- seconds boarders wait at a shut door

function thieves.state() return sim.get(thieves.id, "thieves") end

-- The thieves' hideout on world key: {x, z}.
function thieves.hideout(key)
  local rng = fk.rng("hideout", key)
  local r, a = 7000 + rng:float() * 3000, rng:float() * 2 * math.pi
  return { x = r * fk.math.cos(a), z = r * fk.math.sin(a) }
end

sensors.HAZARDS.raiders = { signature = "thermal", size = { 6, 6 }, stealth = 1, name = "RAIDERS" } -- (only as a contact)

-- Takes a share (thieves.TAKE, from rng) of every good and sample; returns the share in per cent.
local function take(rng)
  local share, e = thieves.TAKE[1] + rng:float() * (thieves.TAKE[2] - thieves.TAKE[1]), require("economy").state()
  for _, stock in ipairs({ e.goods, e.samples }) do
    for name, n in pairs(stock) do stock[name] = n - math.floor(n * share) end -- (each on its own: order does not matter)
  end
  return math.floor(share * 100 + 0.5)
end

-- Steals doll d now (it must be on the ground and here); returns whether it did. It is driven towards the hideout and
-- parked after thieves.DRIVE metres; a share of the stock goes with it.
function thieves.steal(d)
  if d.stolen or dolls.by_id[d.kind].place ~= "ground" or d.kind == "exosuit" or not chain.here(d) then return false end
  local key, s = sensors.state().world, thieves.state()
  local rng = fk.rng("theft", key, s.raids)
  local h = thieves.hideout(key)
  local dx, dz = h.x - d.x, h.z - d.z
  local far = math.max(1, math.sqrt(dx * dx + dz * dz))
  local go = math.min(far, thieves.DRIVE[1] + rng:float() * (thieves.DRIVE[2] - thieves.DRIVE[1]))
  d.stolen, d.auto, d.drive = { to = { x = d.x + dx / far * go, z = d.z + dz / far * go } }, nil, nil
  sim.emit("theft", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, share = take(rng), strength = 0.8 })
  return true
end

-- Whether doll d is left unattended: on the ground here, not stolen, nobody aboard, the Commander farther than
-- thieves.UNATTENDED (and not in a hold: a stowed doll is not in the chain's list).
function thieves.unattended(d)
  if d.kind == "exosuit" or d.stolen or dolls.by_id[d.kind].place ~= "ground" or not chain.here(d) then return false end
  local c, w = chain.current(), chain.walking()
  if c == d or (w and w.doll == d.id) then return false end
  local dx, dz = d.x - c.x, d.z - c.z
  return dx * dx + dz * dz > thieves.UNATTENDED * thieves.UNATTENDED
end

-- A boarding party's way through doll kind's main deck: up the corridor room by room, through each door into the
-- middle of the room and back (a shut door: on to the next room), and last into the cargo deck (a shut door there:
-- they wait). Waypoints {x, z, door = the room whose door it passes, wait = they wait at it, skip = the waypoint after
-- the room, ransack = the room they search there}.
-- The deck boarders come aboard on: a hull-true doll's boarding deck, else the main deck (nil).
local function boarding(kind) return interior.layout(kind).boarding_deck end

function thieves.path(kind)
  local layout, rooms, cargo = interior.deck(kind, boarding(kind)), {}, nil
  for _, r in ipairs(layout.rooms) do
    if r.name == "cargo deck" then cargo = r
    elseif r.door and r.type and r.type ~= "lift" then rooms[#rooms + 1] = r end
  end
  table.sort(rooms, function(a, b) return a.door.z < b.door.z or (a.door.z == b.door.z and a.door.x < b.door.x) end)
  local path = {}
  for _, r in ipairs(rooms) do
    if r.door.z < cargo.door.z then
      local first = #path + 1
      path[first] = { 0, r.door.z }
      path[first + 1] = { r.door.x, r.door.z, door = r.name, skip = first + 4 }
      path[first + 2] = { (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, ransack = r.name }
      path[first + 3] = { r.door.x, r.door.z }
    end
  end
  local door = cargo.door
  path[#path + 1] = { 0, door.z }
  path[#path + 1] = { door.x, door.z, door = cargo.name, wait = true }
  path[#path + 1] = { (cargo.x0 + cargo.x1) / 2, door.z }
  return path
end

-- A boarding party comes aboard doll d; returns it.
function thieves.board(d)
  local layout = interior.deck(d.kind, boarding(d.kind))
  local start = { 0, 0.5 } -- in through the hangar's passage, or the door at the corridor's end
  for _, f in ipairs(layout.fixtures) do
    if f[1] == "tram" and f.stop == "corridor" then start = { 0, -1 } end
  end
  local party = { doll = d.id, members = 3, x = start[1], z = start[2], waited = 0, path = thieves.path(d.kind), step = 1,
    deck = boarding(d.kind) }
  thieves.state().parties[#thieves.state().parties + 1] = party
  sim.emit("boarders", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.9 })
  return party
end

-- Seals the sectors of the doll the Commander is in (every door shut, and kept shut), or unseals them (every door open).
function thieves.seal()
  local s, w = chain.state(), chain.walking()
  local d = w and chain.find(w.doll) or chain.current()
  if not d or d.kind == "exosuit" then return end
  s.doors = s.doors or {}
  d.sealed = not d.sealed or nil
  for _, n in ipairs(interior.layout(d.kind).decks or { 1 }) do -- (every deck's doors)
    for _, r in ipairs(interior.deck(d.kind, n).rooms) do
      if r.door then s.doors[(n > 1 and (d.kind .. "#" .. n) or d.kind) .. "/" .. r.name] = d.sealed end
    end
  end
  sim.emit(d.sealed and "sealed" or "unsealed", { position = { d.x, d.y, d.z }, kind = d.kind, strength = 0.5 })
end

local function stolen_near()
  if chain.current().kind ~= "exosuit" or chain.state().walk then return nil end
  local p = chain.suit()
  for _, d in ipairs(chain.state().dolls) do
    local dx, dz = d.x - p.x, d.z - p.z
    if d.stolen and chain.here(d) and dx * dx + dz * dz < thieves.RECOVER * thieves.RECOVER then return d end
  end
end

function thieves.install()
  thieves.id = sim.create()
  sim.set(thieves.id, "thieves", { parties = {}, raids = 0, world = nil, alone = {} })
  sim.on("seal", function() thieves.seal() end)
  chain.hands[#chain.hands + 1] = {
    hint = function()
      local d = stolen_near()
      return d and ("RECOVER THE " .. dolls.by_id[d.kind].name:upper()) or nil
    end,
    act = function()
      local d = stolen_near()
      if not d then return end
      d.stolen = nil -- the thieves run; the doll is the Commander's again
      require("crews").deed("recovered")
      sim.emit("recovered", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.8 })
    end,
  }
end

-- Raiders set out for doll d: seen thieves.APPROACH metres out, in a direction from the world's stream, a minute away.
function thieves.raid(d)
  local s = thieves.state()
  local a = fk.rng("raid-from", s.world, s.raids):float() * 2 * math.pi
  s.raid = { doll = d.id, x = d.x + thieves.APPROACH * fk.math.cos(a), z = d.z + thieves.APPROACH * fk.math.sin(a),
    from = sim.tick, at = sim.tick + math.floor(thieves.WARNING / sim.dt) }
  sim.emit("raid", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.7 })
  return s.raid
end

-- Every check: how long each doll has been left alone, and whether raiders set out for one.
local function roll(key, s)
  local tier = require("universe").tier_here()
  for _, d in ipairs(chain.state().dolls) do
    local id = "d" .. d.id
    if thieves.unattended(d) then
      s.alone[id] = s.alone[id] or sim.tick
      local alone = (sim.tick - s.alone[id]) * sim.dt
      local chance = thieves.RATE[tier] * thieves.CHECK * sim.dt / 60 * math.min(1, alone / thieves.ALONE)
      if not s.raid and fk.rng("raid", key, s.raids, sim.tick):float() < chance then thieves.raid(d) end
    else
      s.alone[id] = nil
    end
  end
end

-- Each tick of a raid under way: the raiders' contact closes on the doll; they turn away if it is no longer left
-- alone; on arrival they board it (sealed: always) or drive it off.
local function approach(key, s)
  local r, contacts = s.raid, sensors.state().contacts
  local d = chain.find(r.doll)
  if not (d and thieves.unattended(d)) then
    s.raid, contacts.raiders, s.raids = nil, nil, s.raids + 1
    if d then require("crews").deed("raid_off") end
    if d then sim.emit("raid_off", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.4 }) end
    return
  end
  local f = (sim.tick - r.from) / (r.at - r.from)
  contacts.raiders = { id = -1, tick = sim.tick, x = r.x + (d.x - r.x) * f, z = r.z + (d.z - r.z) * f, size = 6,
    kind = "raiders", by = d.kind }
  if sim.tick < r.at then return end
  s.raid, contacts.raiders = nil, nil
  if d.sealed or fk.rng("raid-kind", key, s.raids):chance(0.5) then thieves.board(d) else thieves.steal(d) end
  s.raids = s.raids + 1
end

-- Each tick: raids; stolen dolls are driven off; boarders walk.
function thieves.tick(world_key)
  local s = thieves.state()
  s.alone = s.alone or {} -- (a save from before raids were earned)
  if s.world ~= world_key then s.world, s.alone, s.raid = world_key, {}, nil end
  if s.raid then approach(world_key, s) end
  if sim.tick % thieves.CHECK == 0 then roll(world_key, s) end
  local dt = sim.dt
  for _, d in ipairs(chain.state().dolls) do
    if d.stolen and chain.here(d) then
      local dx, dz = d.stolen.to.x - d.x, d.stolen.to.z - d.z
      local left = math.sqrt(dx * dx + dz * dz)
      if left > 1 then
        local step = math.min(left, thieves.SPEED * dt)
        d.x, d.z = d.x + dx / left * step, d.z + dz / left * step
        d.y = chain.ground(d.x, d.z)
        d.yaw = fk.math.atan2(dx, dz)
      end
    end
  end
  local keep = {}
  for _, party in ipairs(s.parties) do
    local d = chain.find(party.doll)
    if not d then goto continue end -- (its doll was recalled into another: the party is gone with it)
    local open = chain.door_open(d.kind, party.deck)
    local target = party.path[party.step]
    while target.door and not target.wait and not open(target.door) do -- (a shut room: on to the next)
      party.step = target.skip
      target = party.path[party.step]
    end
    local dx, dz = target[1] - party.x, target[2] - party.z
    local left = math.sqrt(dx * dx + dz * dz)
    local blocked = target.wait and not open(target.door) -- (the cargo deck's door)
    if blocked then
      party.waited = party.waited + dt
      if party.waited >= thieves.PATIENCE then
        sim.emit("repelled", { position = { d.x, d.y, d.z }, kind = d.kind, strength = 0.6 })
        party = nil
      end
    elseif left <= thieves.WALK * dt then
      party.x, party.z = target[1], target[2]
      if target.ransack then -- a room searched: a galley's stores go
        d.ransacked = (d.ransacked or 0) + 1
        if target.ransack == "galley" and d.stores then d.stores = math.max(0, d.stores - 4) end
        sim.emit("ransacked", { position = { d.x, d.y, d.z }, room = target.ransack, strength = 0.4 })
      end
      party.step = party.step + 1
      if party.step > #party.path then
        d.looted = (d.looted or 0) + 1
        sim.emit("looted", { position = { d.x, d.y, d.z }, kind = d.kind, strength = 0.8,
          share = take(fk.rng("loot", s.world, d.looted, d.id)) })
        party = nil
      end
    else
      party.x, party.z = party.x + dx / left * thieves.WALK * dt, party.z + dz / left * thieves.WALK * dt
    end
    if party then keep[#keep + 1] = party end
    ::continue::
  end
  s.parties = keep
end

-- The cockpit screen line and the markers' text for stolen dolls (presentation).
function thieves.stolen_list(x, z)
  local out = {}
  for _, d in ipairs(chain.state().dolls) do
    if d.stolen and chain.here(d) then
      local dx, dz = d.x - x, d.z - z
      out[#out + 1] = { doll = d, dist = math.sqrt(dx * dx + dz * dz) }
    end
  end
  return out
end

-- Draws the boarders in the doll the Commander walks in (presentation).
function thieves.draw(state, frame_of)
  local walk = chain.walking()
  if not walk then return 0 end
  local hull, mat4 = require("dolls.hull"), require("mat4")
  state.mesh = state.mesh or fk.gfx.mesh(hull.build({
    { "box", at = { 0, 0.9, 0 }, size = { 0.5, 1.8, 0.35 }, color = require("look").HOSTILE }, -- (gunmetal, a red visor: visual-style)
    { "box", at = { 0, 1.55, 0.18 }, size = { 0.35, 0.12, 0.05 }, color = require("look").DANGER } }, 1))
  local n = 0
  for _, party in ipairs(thieves.state().parties) do
    if party.doll == walk.doll and not walk.docked and (walk.deck or 1) == (party.deck or 1) then
      local frame = frame_of(chain.find(party.doll), nil, party.deck)
      for m = 1, party.members do
        local p = chain.frame_point(frame, party.x + (m - 2) * 0.7, 0, party.z - (m - 1) * 0.8)
        fk.gfx.draw(state.mesh, mat4.multiply(mat4.translation(p[1], p[2], p[3]), mat4.rotation_y(frame.yaw)),
          { roughness = 0.7, indoor = true, emission = { 0.4, 0.05, 0.05 } })
        n = n + 1
      end
    end
  end
  return n
end

return thieves

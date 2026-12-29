-- The Fukuruma chain (doll-chain spec): which dolls are out in the world, where, which ones each holds docked, and
-- which one the Commander is in. Simulation: a saved component, changed only by the deploy, recall and board
-- commands. Places are in the range's local frame (metres, y up from the ground at the range); orbits are parked
-- straight above the range.
local sim = require("fk.sim")
local dolls = require("dolls")
local hull = require("dolls.hull")
local rig = require("dolls.rig")
local mat4 = require("mat4")
local bonus = require("bonus")
local S = require("strings").t -- (text from the string tables)

local chain = {}

chain.REACH = 2.5 -- a doll deploys and boards only what stands within this many of its own sizes (or its parent)

-- The chain at the start of a game: the Jump Ship far above, its station in orbit, the Continental Explorer in the
-- sky to the south, the Land Explorer and the Walker on the ground south of the range, the Commander in the
-- Exosuit on the range (the suit of main.lua). {kind, x, y (ground: above the ground; else above the range), z}
chain.HARBOUR = { 0, 3.6e7, 0 } -- where Harbour is in orbit of the home world (the story's start): above the Jump Ship's orbit
chain.START = {
  { "jump_ship", 0, 3.0e7, 0 }, -- high orbit (drawn with the floating origin: fk.gfx.origin)
  { "space_station", 0, 4.0e5, 0 },
  { "continental_explorer", 0, 3500, -14000 },
  { "land_explorer", 0, 0, -3500 },
  { "walker", 0, 0, -150 },
  { "exosuit", 0, 0, 0 },
}

-- The ground's height at (x, z) in the range's local frame (0 with no ground).
function chain.ground(x, z)
  local g = require("universe").ground()
  if not g then return 0 end
  local R, up, e, n = g.radius, g.up, g.east, g.north
  local d = { up[1] * R + e[1] * x + n[1] * z, up[2] * R + e[2] * x + n[2] * z, up[3] * R + e[3] * x + n[3] * z }
  local l = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
  d[1], d[2], d[3] = d[1] / l, d[2] / l, d[3] / l
  local h = g.surface:height(d[1], d[2], d[3])
  return (R + h) * (d[1] * up[1] + d[2] * up[2] + d[3] * up[3]) - (R + g.surface:height(up[1], up[2], up[3]))
end

local function place(kind, x, y, z)
  if dolls.by_id[kind].place == "ground" then return x, chain.ground(x, z) + y, z end
  return x, y, z
end

local function holds(kind) -- what a newly made doll carries docked
  local h = {}
  for k, n in pairs(dolls.by_id[kind].carries) do h[k] = n end
  return h
end

-- What the doll of kind docked in d holds: the one that docked (whole, at Harbour), else a new one's.
function chain.docked_hold(d, kind) return d.kept and d.kept[kind] and d.kept[kind].hold or holds(kind) end

function chain.state() return sim.get(chain.id, "chain") end

function chain.find(id)
  for _, d in ipairs(chain.state().dolls) do
    if d.id == id then return d end
  end
end

-- The doll the Commander is in.
function chain.current() return chain.find(chain.state().at) end

-- The Commander is on foot (in the Exosuit, steering the suit of the range).
function chain.on_foot() return chain.current().kind == "exosuit" and not chain.state().walk end

local function distance(a, b)
  local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Is doll d in the star system the range is in? Only the Jump Ship leaves a system; what it deployed stays there.
-- How much of its speed and sensor range a damaged doll keeps: 1 whole, 1 - DAMAGED wrecked.
chain.DAMAGED = 0.5
function chain.damaged(d) return 1 - chain.DAMAGED * (d.damage or 0) end

-- Whether a doll of kind has its sectors sealed (thieves.seal): its doors stay shut until it is unsealed.
function chain.sealed(kind)
  for _, d in ipairs(chain.state().dolls) do if d.kind == kind and d.sealed then return true end end
  return false
end

local function here(d)
  if d == nil then return false end -- (docked away, at Harbour)
  local u = require("universe").state()
  if d.world and d.world ~= u.place then return false end -- (Harbour stays at its world)
  return d.system == nil or d.system == u.seed
end
chain.here = here

local function near(a, b)
  return distance(a, b) <= math.max(dolls.by_id[a.kind].size_m, dolls.by_id[b.kind].size_m) * chain.REACH
end

-- Can the Commander go from doll a to doll b? A Drop Ship docks with any doll near it, either way. Otherwise b is a's
-- parent or child: in orbit both (their hangars), or on and over the ground both and near. Between orbit and the
-- ground only a Drop Ship goes.
local function linked(a, b)
  if not here(a) or not here(b) then return false end
  if a.stolen or b.stolen then return false end -- (thieves.lua: in other hands until recovered)
  if a.kind == "drop_ship" or b.kind == "drop_ship" then return near(a, b) end
  if b.parent ~= a.id and a.parent ~= b.id then return false end
  local ao, bo = dolls.by_id[a.kind].place == "orbit", dolls.by_id[b.kind].place == "orbit"
  if ao or bo then return ao and bo end
  return near(a, b)
end

chain.linked = function(a, b) return linked(a, b) end -- (the journal asks: contracts.lua)
chain.TELEPORT = { jump_ship = true, space_station = true } -- the teleport network's nodes

-- The physics world's columns for the legs of the dolls standing on the ground (not the Exosuit, which is the
-- suit's own body): made when a doll is out, moved with it, removed when it is recalled. Their IDs are part of the
-- doll's saved state, like the bodies themselves are part of the physics world's.
local function solid(d)
  local def = dolls.by_id[d.kind]
  if d.kind == "exosuit" or def.place ~= "ground" or not chain.world then return end
  if not here(d) then -- left behind in another system: not in this world's physics
    for _, id in ipairs(d.bodies or {}) do chain.world:remove(id) end
    d.bodies = nil
    return
  end
  local feet = def.feet or hull.feet(def.hull, def.size_m)
  local c, s = fk.math.cos(d.yaw or 0), fk.math.sin(d.yaw or 0)
  d.bodies = d.bodies or {}
  for i, f in ipairs(feet) do
    local x, z = d.x + f[1] * c + f[2] * s, d.z - f[1] * s + f[2] * c
    local at = { x, d.y + f[4] / 2, z }
    if d.bodies[i] then chain.world:set(d.bodies[i], { position = at })
    else d.bodies[i] = chain.world:add({ shape = "box", size = { f[3], f[4], f[3] }, position = at, kinematic = true }) end
  end
end

local function unsolid(d)
  for _, id in ipairs(d.bodies or {}) do chain.world:remove(id) end
  d.bodies = nil
end

chain.LANDED = 16000 -- metres from the Continental Explorer to the Drop Ship that brought it

-- The story's start (story-start spec), into list: Harbour over the home world, the Jump Ship out of it in high orbit, a
-- Space Station at each of the system's planets; on the home world the station's Drop Ship landed, its Continental
-- Explorer out, and out of that a Land Explorer (the last: the Commander sits in it).
function chain.field(list)
  local universe = require("universe")
  local u = universe.state()
  local worlds = universe.planets(universe.view().sys)
  local function add(kind, parent, x, y, z, world, out) -- (out: {kind, how many} of its hold are out)
    local h = holds(kind)
    if out then h[out[1]] = h[out[1]] - out[2] end
    list[#list + 1] = { id = #list + 1, kind = kind, parent = parent, x = x, y = y, z = z, yaw = 0, speed = 0, stride = 0, hold = h,
      system = u.seed, world = world }
    return #list
  end
  local S0 = chain.START
  local harbour = add("harbour", nil, chain.HARBOUR[1], chain.HARBOUR[2], chain.HARBOUR[3], u.place, { "jump_ship", 1 })
  local ship = add("jump_ship", harbour, S0[1][2], S0[1][3], S0[1][4], nil, { "space_station", #worlds })
  local station
  for _, w in ipairs(worlds) do
    local id = add("space_station", ship, S0[2][2], S0[2][3], S0[2][4], w, w == u.place and { "drop_ship", 1 } or nil)
    if w == u.place then station = id end
  end
  local ce, le = S0[3], S0[4]
  local x, z, y = ce[2], ce[4]
  for i = 0, 7 do -- (the highest ground round it: out of the sea)
    local a = i * math.pi / 4
    local px, pz = ce[2] + chain.LANDED * fk.math.cos(a), ce[4] + chain.LANDED * fk.math.sin(a)
    local h = chain.ground(px, pz)
    if not y or h > y then x, y, z = px, h, pz end
  end
  local drop = add("drop_ship", station, x, y, z, u.place, { "continental_explorer", 1 })
  list[drop].landed = true
  local explorer = add("continental_explorer", drop, ce[2], ce[3], ce[4], u.place, { "land_explorer", 1 })
  add("land_explorer", explorer, place(le[1], le[2], le[3], le[4]))
  list[#list].world = u.place
end

-- The Jump Ship docks at Harbour, whole; the Commander stands up from its seat in the berth.
function chain.dock(ship, harbour)
  local s = chain.state()
  for i, o in ipairs(s.dolls) do
    if o == ship then table.remove(s.dolls, i) break end
  end
  harbour.kept = harbour.kept or {}
  harbour.kept.jump_ship, harbour.hold.jump_ship, ship.auto = ship, (harbour.hold.jump_ship or 0) + 1, nil
  local seat, deck = require("interior").find("jump_ship", "seat")
  s.at, s.walk = harbour.id, { doll = harbour.id, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck }
  sim.emit("dock", { position = { harbour.x, harbour.y, harbour.z }, kind = ship.kind, id = harbour.id, strength = 0.8 })
end

-- Sets up the component and the commands. suit(): the suit's state {x, y, z}; move_suit(x, y, z): puts the suit
-- (feet) there; world (optional): the physics world the legged dolls stand in.
function chain.install(suit, move_suit, world, story)
  chain.world, chain.hands, chain.walk_hands = world, {}, {}
  chain.id = sim.create()
  local list, parent = {}, nil
  for i, s in ipairs(story and {} or chain.START) do
    local x, y, z = place(s[1], s[2], s[3], s[4])
    local h = holds(s[1])
    local nxt = chain.START[i + 1]
    if nxt and h[nxt[1]] then h[nxt[1]] = h[nxt[1]] - 1 end -- the next one down is out
    list[i] = { id = i, kind = s[1], parent = parent, x = x, y = y, z = z, yaw = 0, speed = 0, stride = 0, hold = h,
      system = require("universe").state().seed }
    parent = i
  end
  -- the Drop Ship that brought the Continental Explorer down from the station waits beside it, its hold empty: the
  -- Continental Explorer is its cargo, out (the station carries Drop Ships, and each Drop Ship a Continental Explorer)
  if story then
    chain.field(list)
    sim.set(chain.id, "chain", { dolls = list, at = #list, next = #list + 1,
      doors = { ["harbour/" .. require("interior").BRIDGE.name] = true } }) -- (the carving: shut)
  else
  local ce, station = list[3], list[2]
  station.hold.drop_ship = (station.hold.drop_ship or 0) - 1
  local drop = holds("drop_ship")
  drop.continental_explorer = 0
  list[#list + 1] = { id = #list + 1, kind = "drop_ship", parent = station.id, x = ce.x + 16000, y = ce.y, z = ce.z, yaw = 0,
    speed = 0, stride = 0, hold = drop, system = ce.system }
  ce.parent = list[#list].id
  sim.set(chain.id, "chain", { dolls = list, at = #list - 1, next = #list + 1 })
  end
  chain.suit, chain.move_suit = suit, move_suit

  -- a docked doll of kind out of doll c, beside it; returns it (or nil when c holds none)
  local function deploy(c, kind)
    local s = chain.state()
    if not (c.hold[kind] and c.hold[kind] > 0) then return nil end
    local o = dolls.by_id[kind].offset
    local x, y, z = c.x + o[1], (dolls.by_id[kind].place == "orbit" and 0 or c.y) + o[2], c.z + o[3]
    if dolls.by_id[kind].place == "ground" then x, y, z = place(kind, x, o[2], z) end
    c.hold[kind] = c.hold[kind] - 1
    local d = c.kept and c.kept[kind] -- (a doll docked whole, at Harbour: the same doll goes out again)
    if d then
      c.kept[kind] = nil
      d.x, d.y, d.z, d.yaw, d.speed, d.system = x, y, z, c.yaw or 0, 0, c.system
    else
      d = { id = s.next, kind = kind, parent = c.id, x = x, y = y, z = z, yaw = c.yaw or 0, speed = 0, stride = 0,
        hold = holds(kind), system = c.system, world = kind ~= "jump_ship" and require("universe").state().place or nil,
        site = require("universe").state().site, damage = c.damaged and c.damaged[kind] }
      s.next = s.next + 1
      if c.damaged then c.damaged[kind] = nil end
    end
    s.dolls[#s.dolls + 1] = d
    if kind == "exosuit" then move_suit(x, y, z) end
    sim.emit("deploy", { position = { x, y, z }, kind = kind, id = d.id, strength = 1 })
    return d
  end
  chain.deploy_from = deploy

  sim.on("deploy", function(args) -- a docked doll out of the one the Commander is in, beside it
    deploy(chain.current(), args.kind)
  end)

  sim.on("use", function(args) chain.use(args) end) -- the Commander's hand: interior.lua's fixtures and doors

  sim.on("recall", function(args) -- a child of the Commander's doll back into its hold (nobody in it, nothing out)
    local c, s = chain.current(), chain.state()
    local d = chain.find(args.id)
    local carried = c.kind == "drop_ship" and d and dolls.by_id.drop_ship.carries[d.kind] and near(c, d) and here(d)
    if not d or (d.parent ~= c.id and not carried) then return end -- (a Drop Ship takes in a doll it can carry, near it)
    for _, o in ipairs(s.dolls) do
      if o.parent == d.id then return end
    end
    for i, o in ipairs(s.dolls) do
      if o == d then table.remove(s.dolls, i) break end
    end
    unsolid(d)
    c.hold[d.kind] = (c.hold[d.kind] or 0) + 1
    if d.damage then -- (its damage goes into the hold with it, until the Harbour yard repairs it: yard.lua)
      c.damaged = c.damaged or {}
      c.damaged[d.kind] = math.max(c.damaged[d.kind] or 0, d.damage)
    end
    sim.emit("recall", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, into = c.id, yaw = d.yaw, strength = 0.8 })
  end)

  sim.on("board", function(args) -- the Commander goes to the controls of a parent or child doll nearby
    local c = chain.current()
    local d = chain.find(args.id)
    if not d or not linked(c, d) then return end
    c.drive = nil -- the doll left behind stops
    if d.kind == "harbour" then -- the Jump Ship docks at Harbour, whole; the Commander stands up from its seat in the berth
      if c.kind == "jump_ship" then chain.dock(c, d) end
      return
    end
    chain.state().at, chain.state().walk = d.id, nil -- (at its controls)
    sim.emit("board", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.6 })
  end)

  sim.on("teleport", function(args) -- between the Jump Ship and the stations, however far apart (teleport network)
    local c, d = chain.current(), chain.find(args.id)
    if not d or d == c or not chain.TELEPORT[c.kind] or not chain.TELEPORT[d.kind] then return end
    chain.state().at, chain.state().walk = d.id, nil
    sim.emit("teleport", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 1 })
  end)

  sim.on("autopilot", function(args) -- the doll the Commander sits in goes to another doll by itself
    local c, d = chain.current(), chain.find(args.id)
    local ctl = dolls.by_id[c.kind].controller
    if not d or d == c or not ctl or ctl.kind == "fixed" then return end
    c.auto = d.id
    sim.emit("autopilot", { position = { c.x, c.y, c.z }, kind = c.kind, id = d.id, strength = 0.5 })
  end)
  chain.install_drive()
end

-- What the player's buttons aim at (presentation; the commands check again): the parent doll; the nearest child out
-- in the world; the first kind (by name) the current doll holds docked, Drop Ships last.
function chain.up()
  local p = chain.current().parent
  return p and here(chain.find(p)) and p or nil
end

function chain.down()
  local c, best, id = chain.current(), math.huge, nil
  for _, d in ipairs(chain.state().dolls) do
    if d.parent == c.id and here(d) and distance(c, d) < best then best, id = distance(c, d), d.id end
  end
  return id
end

-- Is the suit out in this system (an Exosuit deployed here)? Otherwise it is neither simulated nor drawn.
function chain.suit_out()
  for _, d in ipairs(chain.state().dolls) do
    if d.kind == "exosuit" and here(d) then return true end
  end
  return false
end

-- The teleport button's target: from the Jump Ship the first station, from a station the Jump Ship (or nil).
function chain.teleport_target()
  local c = chain.current()
  if not chain.TELEPORT[c.kind] then return nil end
  for _, d in ipairs(chain.state().dolls) do
    if d ~= c and here(d) and chain.TELEPORT[d.kind] and (c.kind ~= d.kind) then return d.id end
  end
end

-- The autopilot button's target: a Drop Ship high up heads for the nearest Continental Explorer, low down for the
-- nearest doll in orbit; any other doll walks or flies back to its parent.
function chain.autopilot_target()
  local c = chain.current()
  if c.kind ~= "drop_ship" then return c.parent end
  if chain.homeward and chain.homeward() and c.parent and here(chain.find(c.parent)) then return c.parent end -- (contracts.lua: going home: up)
  local high = c.y - chain.ground(c.x, c.z) > 50000
  local best, id = math.huge, nil
  for _, d in ipairs(chain.state().dolls) do
    local fits = here(d) and (high and d.kind == "continental_explorer" or not high and dolls.by_id[d.kind].place == "orbit")
    if fits and distance(c, d) < best then best, id = distance(c, d), d.id end
  end
  if not id and c.parent and here(chain.find(c.parent)) then id = c.parent end -- (high, no explorer out: its station)
  return id
end

function chain.next_kind()
  local kinds = {}
  for k, n in pairs(chain.current().hold) do
    if n > 0 then kinds[#kinds + 1] = k end
  end
  table.sort(kinds, function(a, b)
    if (a == "drop_ship") ~= (b == "drop_ship") then return b == "drop_ship" end
    return a < b
  end)
  return kinds[1]
end

local function label(kind) return dolls.by_id[kind].name:upper() end

local function metres(m)
  if m >= 10000 then return string.format("%.0f KM", m / 1000) end
  if m >= 1000 then return string.format("%.1f KM", m / 1000) end
  return string.format("%.0f M", m)
end

-- What the screens of the doll the Commander is in show (presentation): one list of lines per screen.
function chain.screens()
  local c, s = chain.current(), chain.state()
  local hold, out = { S("screen.hold") }, { S("screen.out") }
  local kinds = {}
  for k, n in pairs(c.hold) do
    if n > 0 then kinds[#kinds + 1] = k end
  end
  table.sort(kinds)
  for _, k in ipairs(kinds) do hold[#hold + 1] = label(k) .. " " .. c.hold[k] end
  if #hold == 1 then hold[2] = S("screen.empty") end
  for _, d in ipairs(s.dolls) do
    if here(d) and (d.parent == c.id or d.id == c.parent) then out[#out + 1] = label(d.kind) .. " " .. metres(distance(c, d)) end
  end
  if #out == 1 then out[2] = S("screen.none") end
  local target = c.auto and chain.find(c.auto)
  local list = { { label(c.kind), S("screen.controls") }, hold, out,
    { S("screen.altitude"), metres(math.max(0, c.y - chain.ground(c.x, c.z))) }, { S("screen.keys_up"), S("screen.keys_deploy") },
    target and { S("screen.autopilot"), label(target.kind) .. " " .. metres(distance(c, target)) } or { S("screen.autopilot"), S("screen.autopilot_off") },
    { S("screen.teleport"), chain.TELEPORT[c.kind] and S("screen.teleport_ready") or S("screen.no_node") } }
  if chain.sensor_screen then list[#list + 1] = chain.sensor_screen(c) end -- (sensors.lua)
  if chain.wear_screen then list[#list + 1] = chain.wear_screen(c) end -- (living.lua)
  for i = #list + 1, 8 do list[i] = { S("screen.systems"), S("screen.nominal") } end
  return list
end

-- Steering (vehicle controllers): throttle and turn (-1..1) and lift (-1..1, flying dolls) for the doll the
-- Commander sits in. Each doll's controller (its definition's controller field) moves it every tick:
--   legged {speed, accel, turn, stride}: walks on the ground; a stomp event every stride (metres)
--   flight {speed, accel, turn, climb, min_altitude}: flies, no lower than min_altitude above the ground
--   orbit: goes round the world at its height (stations, the Jump Ship); fixed: holds its place
-- Co-op (net.lua): the doll player p (2 and up) is at the controls of, or nil. Co-pilots fly or walk other dolls of the
-- chain than the Commander's, here and not stolen.
function chain.pilot(p)
  local id = chain.state().pilots and chain.state().pilots[p]
  return id and chain.find(id) or nil
end

function chain.install_drive()
  sim.on("pilot", function(args) -- a co-pilot takes the controls of the next doll (dir: 1 or -1)
    local p = tonumber(args.player) or 1
    if p < 2 then return end
    local s, c = chain.state(), chain.current()
    local list = {}
    for _, d in ipairs(s.dolls) do
      local ctl = dolls.by_id[d.kind].controller
      if d ~= c and d.kind ~= "exosuit" and here(d) and not d.stolen and ctl and ctl.kind ~= "fixed"
        and dolls.by_id[d.kind].place ~= "orbit" then -- (on or over the ground: the camera follows the Commander's floating origin)
        list[#list + 1] = d
      end
    end
    if #list == 0 then return end
    local at = 0
    for i, d in ipairs(list) do if s.pilots and s.pilots[p] == d.id then at = i end end
    local d = list[(at - 1 + (args.dir == -1 and -1 or 1)) % #list + 1]
    s.pilots = s.pilots or {}
    s.pilots[p] = d.id
    sim.emit("board", { position = { d.x, d.y, d.z }, kind = d.kind, id = d.id, strength = 0.4, player = p })
  end)
  sim.on("drive", function(args)
    local c = (tonumber(args.player) or 1) > 1 and chain.pilot(tonumber(args.player)) or chain.current() -- (a co-pilot's doll)
    if not c or c.kind == "exosuit" then return end
    local function clamp(v) return math.max(-1, math.min(1, tonumber(v) or 0)) end
    c.drive = { throttle = clamp(args.throttle), turn = clamp(args.turn), lift = clamp(args.lift) }
    if c.drive.throttle ~= 0 or c.drive.turn ~= 0 or c.drive.lift ~= 0 then c.auto = nil end -- the hands take over
  end)
end

-- Doll d's distance from the world's centre, and the ground's (its surface straight below d), in metres. Flying
-- dolls keep their height this way, so they can follow the world's curve all the way round (to a station on the far
-- side); near the range it is the same as the height above chain.ground.
local function radial(d)
  local g = require("universe").ground()
  if not g then return d.y, 0 end
  local R = -g.centre[2]
  local x, y, z = d.x, d.y + R, d.z
  local r = math.sqrt(x * x + y * y + z * z)
  if r < 1e-6 then return 0, R end
  local up, e, n = g.up, g.east, g.north
  local dir = { (e[1] * x + up[1] * y + n[1] * z) / r, (e[2] * x + up[2] * y + n[2] * z) / r, (e[3] * x + up[3] * y + n[3] * z) / r }
  return r, R + g.surface:height(dir[1], dir[2], dir[3]) - g.surface:height(up[1], up[2], up[3])
end

-- Autopilot: the drive that takes doll d towards doll t (turning by the side the target lies on; no angles, so only
-- arithmetic), or nil once it is there (within half its reach), which ends the autopilot.
local function autopilot(d, t, ctl)
  local dx, dy, dz = t.x - d.x, t.y - d.y, t.z - d.z
  local flat = math.sqrt(dx * dx + dz * dz)
  if math.sqrt(flat * flat + dy * dy) <= math.max(dolls.by_id[d.kind].size_m, dolls.by_id[t.kind].size_m) * chain.REACH * 0.5 then
    return nil
  end
  local fx, fz = fk.math.sin(d.yaw), fk.math.cos(d.yaw)
  local ahead = flat > 1e-6 and (fx * dx + fz * dz) / flat or 1
  local left = flat > 1e-6 and (fz * dx - fx * dz) / flat or 0 -- the side a larger yaw turns to
  local turn = ahead < 0 and (left >= 0 and 1 or -1) or math.max(-1, math.min(1, left * 4))
  local climb = dy -- towards a doll in orbit: up or down to its distance from the world's centre, not its local height
  if dolls.by_id[t.kind].place == "orbit" then climb = radial(t) - radial(d) end
  local lift = ctl.kind == "flight" and math.max(-1, math.min(1, climb / math.max(500, flat * 0.2))) or 0
  return { throttle = ahead < 0.3 and 0.3 or 1, turn = turn, lift = lift }
end

-- How fast a doll may go: flying dolls faster the higher they are (thin air; a Drop Ship from orbit), up to 15 km/s
-- (an orbiting station goes round at about 7.7 km/s).
-- Worn engines go slower (living.lua: chain.speed_factor).
local function top_speed(d, ctl)
  local worn = (chain.speed_factor and chain.speed_factor(d) or 1) * bonus.factor("speed", d) -- (crews: drivers, pilots)
    * chain.damaged(d) -- (a damaged doll is slower)
  if d.auto then worn = worn * bonus.factor("autopilot", d) * (d.kind == "drop_ship" and bonus.factor("drop_autopilot") or 1) end
  if ctl.kind ~= "flight" then return ctl.speed * worn end
  local r, ground = radial(d)
  if r - ground < 5000 then worn = worn * bonus.factor("low_speed", d) end
  return math.min(15000, ctl.speed * (1 + math.max(0, r - ground) / 1000)) * worn
end

-- An orbiting doll goes round the world on a circle through the plane over the range (x up from its centre),
-- starting overhead, at the speed its height needs: sqrt(GM / r^3), GM from the world's gravity and radius.
local function orbit(d, dt)
  local g = require("universe").ground()
  if not g then return end
  local R = -g.centre[2] -- the world's centre lies straight below the range
  d.altitude = d.altitude or d.y
  local r = R + d.altitude
  local gravity = chain.world and -chain.world:gravity()[2] or 9.81
  d.theta = (d.theta or 0) + math.sqrt(gravity * R * R / (r * r * r)) * dt
  d.x, d.y, d.z = r * fk.math.sin(d.theta), -R + r * fk.math.cos(d.theta), 0
end

-- A flying doll's autopilot: a transfer around the world's centre in the plane over the range. Its distance from the
-- centre goes towards the target's and its angle turns towards the target's, both at its top speed (no angles are
-- computed: the target's direction is taken once within a step's turn, else the doll turns a step its way); its
-- sideways offset (z) closes in too. Up to orbit, round to a station on the far side, and back down alike.
local function transfer(d, t, ctl, dt)
  local R = -require("universe").ground().centre[2]
  local ax, ay, bx, by = d.x, d.y + R, t.x, t.y + R
  local ra, rb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
  local top = top_speed(d, ctl)
  if dolls.by_id[t.kind].place == "orbit" then -- (catching a station up: six times its orbital speed, on any world)
    local gravity = chain.world and -chain.world:gravity()[2] or 9.81
    top = math.max(top, 6 * math.sqrt(gravity * R * R / rb) * bonus.factor("catch", t)) -- (crews: the target's traffic control, helm)
  end
  local step = top * dt
  local r = ra + math.max(-step, math.min(step, rb - ra))
  local cos, sin = (ax * bx + ay * by) / (ra * rb), (ax * by - ay * bx) / (ra * rb)
  local turn = step / ra
  local ux, uy
  if cos >= fk.math.cos(turn) then ux, uy = bx / rb, by / rb
  else
    local c, s = fk.math.cos(turn), fk.math.sin(turn) * (sin >= 0 and 1 or -1)
    ux, uy = (ax * c - ay * s) / ra, (ax * s + ay * c) / ra
  end
  d.x, d.y = ux * r, uy * r - R
  d.z = d.z + math.max(-step, math.min(step, t.z - d.z))
  d.speed = top
  local rr, floor = radial(d) -- never below its floor
  floor = floor + ctl.min_altitude
  if d.landed then d.landed = rr < floor or nil -- (taking off: up to its floor first)
  elseif rr < floor then
    local k = floor / rr
    d.x, d.y, d.z = d.x * k, (d.y + R) * k - R, d.z * k
  end
end

local function steer(d, dt)
  local ctl = dolls.by_id[d.kind].controller
  if ctl and ctl.kind == "orbit" then return orbit(d, dt) end
  if d.escort then -- arrived beside a station: keeping pace with it until the Commander steers or leaves
    local t, drive = chain.find(d.escort[1]), d.drive
    if t and not d.auto and chain.current() == d and not (drive and (drive.throttle ~= 0 or drive.turn ~= 0 or drive.lift ~= 0)) then
      d.x, d.y, d.z, d.speed = t.x + d.escort[2], t.y + d.escort[3], t.z + d.escort[4], 0
      return
    end
    d.escort = nil
  end
  if ctl and ctl.kind == "flight" and d.auto and require("universe").ground() then -- flying on autopilot: a transfer
    local t = chain.find(d.auto)
    if t and autopilot(d, t, ctl) then return transfer(d, t, ctl, dt) end
    if t and dolls.by_id[t.kind].place == "orbit" then d.escort = { t.id, d.x - t.x, d.y - t.y, d.z - t.z } end
  end
  if not ctl or ctl.kind == "fixed" then return end
  if d.landed and not d.auto and (d.drive and d.drive.lift or 0) <= 0 then return end -- (down on its legs until it climbs)
  d.yaw, d.speed, d.stride = d.yaw or 0, d.speed or 0, d.stride or 0 -- (games saved before the controllers)
  local drive = d.drive or { throttle = 0, turn = 0, lift = 0 }
  local hazard = d.auto and chain.hazard_ahead and chain.hazard_ahead(d) -- (sensors.lua: a detected hazard in the way)
  if hazard then -- the autopilot stops short of it, and hands back to the Commander
    d.auto = nil
    sim.emit("hazard_stop", { position = { d.x, d.y, d.z }, kind = d.kind, hazard = hazard.kind, strength = 0.7 })
  end
  if d.auto then
    local t = chain.find(d.auto)
    drive = t and autopilot(d, t, ctl) or { throttle = 0, turn = 0, lift = 0 }
    if not t or drive.throttle == 0 then
      d.auto = nil
      if t then sim.emit("arrived", { position = { d.x, d.y, d.z }, kind = d.kind, id = t.id, strength = 0.5 }) end
    end
  end
  local top = top_speed(d, ctl)
  local want, step = drive.throttle * top, ctl.accel * dt * top / ctl.speed
  d.speed = d.speed + math.max(-step, math.min(step, want - d.speed))
  d.yaw = d.yaw + drive.turn * ctl.turn * dt * math.min(1, 0.3 + math.abs(d.speed) / ctl.speed)
  local dx, dz = fk.math.sin(d.yaw) * d.speed * dt, fk.math.cos(d.yaw) * d.speed * dt
  if ctl.kind == "legged" and d.speed ~= 0 then -- (varied-terrain spec) no climbing slopes steeper than the doll's grade
    local reach = math.max(dolls.by_id[d.kind].size_m * 0.5, 8) * (d.speed > 0 and 1 or -1)
    local rise = chain.ground(d.x + fk.math.sin(d.yaw) * reach, d.z + fk.math.cos(d.yaw) * reach) - chain.ground(d.x, d.z)
    if rise / math.abs(reach) > (ctl.grade or 0.7) * bonus.factor("grade", d) then
      if not d.steep then sim.emit("too_steep", { position = { d.x, d.y, d.z }, kind = d.kind, strength = 0.5 }) end
      d.speed, dx, dz, d.steep, d.auto = 0, 0, 0, true, nil -- (the autopilot hands back control)
    else
      d.steep = nil
    end
  end
  d.x, d.z = d.x + dx, d.z + dz
  local ground = chain.ground(d.x, d.z)
  if ctl.kind == "legged" then
    d.y = ground
    d.stride = d.stride + math.sqrt(dx * dx + dz * dz)
    if d.stride >= ctl.stride then -- a foot comes down: the ground shakes, the cabin jolts
      d.stride = d.stride - ctl.stride
      sim.emit("stomp", { position = { d.x, d.y, d.z }, kind = d.kind,
        strength = math.min(1, dolls.by_id[d.kind].size_m / 600 + 0.35) })
    end
  else
    d.y = d.y + drive.lift * ctl.climb * dt * top / ctl.speed -- (faster up high too)
    local r, floor = radial(d)
    floor = floor + ctl.min_altitude
    if d.landed then d.landed = r < floor or nil -- (taking off: it climbs to its floor)
    elseif r < floor then -- no lower than the floor over the ground below it, measured from the world's centre
      local R = -require("universe").ground().centre[2]
      local k = floor / r
      d.x, d.y, d.z = d.x * k, (d.y + R) * k - R, d.z * k
    end
  end
end

-- On foot inside the dolls (vessel-interiors spec). state.walk = {doll (the doll whose hold or rooms), docked (the
-- kind docked in its hangar the Commander is inside, or nil), x, z (interior frame), wx, wz (wanted velocity)} while
-- the Commander walks as a human; nil when seated or in the Exosuit. Doors: state.doors[kind .. "/" .. room] = true
-- while shut (saved: the doors' deltas).
local interior = require("interior")

chain.WALK = 1.1 -- the human's speed against the suit's move command (a 2.9 m/s walk, 6.9 m/s sprinting)

function chain.walking() return chain.state().walk end

-- Whether a door of doll kind (on deck, 1 by default) is open: only the shut ones are kept, so a doll with hundreds of
-- rooms on many decks stores just what was changed.
local function door_key(kind, deck, name) return (deck and deck > 1) and (kind .. "#" .. deck .. "/" .. name) or (kind .. "/" .. name) end
local function door_open(kind, deck)
  local doors = chain.state().doors or {}
  return function(name) return not doors[door_key(kind, deck, name)] end
end
chain.door_open = door_open

-- The walk's layout kind: the docked doll's, else the doll's own.
function chain.walk_kind(w)
  w = w or chain.state().walk
  return w and (w.docked or chain.find(w.doll).kind)
end

-- Whether a docked walk is on the docked doll's own decks (a hull-true doll docked: w.deck is its deck), else on the
-- docked doll's main deck (w.deck: the parent's deck, where its ramp is).
local function own_decks(w) return w.docked and interior.layout(w.docked).hull_true end

-- The layout the walk is on: a docked doll's main deck (or its deck, hull-true), else the doll's deck the Commander is on.
function chain.walk_layout(w)
  w = w or chain.state().walk
  if not w then return nil end
  if w.docked then return own_decks(w) and interior.deck(w.docked, w.deck) or interior.layout(w.docked) end
  return interior.deck(chain.find(w.doll).kind, w.deck)
end

-- The move command while walking: the wanted velocity in the doll's frame (main.lua's helmet turns from its front).
function chain.walk_input(x, z)
  local w = chain.state().walk
  if w then w.wx, w.wz = x * chain.WALK, z * chain.WALK end
end

chain.TRAM = 12 -- seconds a tram ride takes at most (speed: at least 40 m/s), on a line without a profile of its own

-- A ride's speed this tick with a profile (jump-ship-interior spec): up by accel, at most top, and never faster than
-- it can stop in the left metres; at least 1 m/s, so it arrives.
local function pace(v, left, accel, top, dt)
  return math.max(1, math.min(top, v + accel * dt, math.sqrt(2 * accel * left)))
end
chain.pace = pace

-- A lift's profile for a ride of D metres: a deck's step slowly, the long shafts (to the Crown, out to a platform) at
-- 1 g up to 400 m/s.
function chain.lift_profile(D)
  if D > 500 then return 9.81, 400 end
  return 1.5, 3
end

local function walk_tick(dt)
  local w = chain.state().walk
  local quick = w and (w.ride or w.lift) and bonus.factor("rides", chain.find(w.doll)) or 1 -- (crews: operations)
  if w and w.ride then -- on the tram: carried to the stop, the walk held
    local r = w.ride
    local dx, dz = r[1] - w.x, r[2] - w.z
    local left = math.sqrt(dx * dx + dz * dz)
    if r.accel then r.v = pace(r.v or 0, left, r.accel * quick, r.top * quick, dt) end
    local step = (r.accel and r.v or math.max(40, r[3] / chain.TRAM) * quick) * dt
    if left <= step then
      w.x, w.z, w.ride = r[1], r[2] + 1.5, nil -- (off the tram, beside its stop)
      local d = chain.find(w.doll)
      sim.emit("tram_stop", { position = { d.x, d.y, d.z }, strength = 0.3 })
    else w.x, w.z = w.x + dx / left * step, w.z + dz / left * step end
    return
  end
  if w and w.lift then -- in a lift: carried to its deck, the walk held
    local l = w.lift
    l.v = pace(l.v, l.D - l.d, l.accel * quick, l.top * quick, dt)
    l.d = math.min(l.D, l.d + l.v * dt)
    if l.d >= l.D then
      w.deck, w.x, w.z, w.lift = l.to > 1 and l.to or nil, l.x, l.z, nil
      if l.board then w.docked = l.board end -- (a boarding lift, up: out into the docked doll)
      local d = chain.find(w.doll)
      sim.emit("lift_stop", { position = { d.x, d.y, d.z }, deck = l.to, strength = 0.3 })
    end
    return
  end
  if not w or not w.wx then return end
  interior.move(chain.walk_layout(w), w, w.wx * dt, w.wz * dt, door_open(chain.walk_kind(w), w.deck))
end

local function fixture(layout, name, kind)
  for _, f in ipairs(layout.fixtures) do
    if f[1] == name and (not kind or f.kind == kind) then return f end
  end
end

-- Where a doll's interior stands: {x, y, z (its floor's origin in the range's frame), yaw}. Its bridge seat is where
-- the doll's seat is (cockpit.EYE above the floor), so the cabin seen from the seat and walked into are the same
-- place. A docked doll's interior stands at the top of its boarding lift in its parent's hangar.
function chain.interior_frame(d, docked, deck)
  local cockpit = require("dolls.cockpit")
  local own = docked and interior.layout(docked).hull_true -- (a hull-true doll docked: deck is its own, not the parent's)
  local at = not own and deck or nil -- the parent's deck
  local seat, layout = chain.seat(d), interior.layout(d.kind)
  local c, s = fk.math.cos(d.yaw or 0), fk.math.sin(d.yaw or 0)
  local frame
  if layout.hull_true then -- in the hull's own frame (as chain.draw places it), each deck at its level and origin
    local L = interior.deck(d.kind, at)
    local o = L.origin or { 0, 0 }
    frame = { x = d.x + o[1] * c + o[2] * s, y = d.y - 0.05 + L.level, z = d.z - o[1] * s + o[2] * c, yaw = d.yaw or 0 }
  else
    local sz = layout.seat[2]
    frame = { x = seat[1] - sz * s, y = seat[2] - cockpit.EYE - ((at or 1) - 1) * interior.DECK, z = seat[3] - sz * c,
      yaw = d.yaw or 0 } -- (lower decks below the main one)
  end
  if own then -- where its parent draws it (main.lua): in the middle of its hangar, its decks at their levels and origins
    local hall
    for _, r in ipairs(layout.rooms) do if r.docked == docked then hall = r end end
    local L = interior.deck(docked, deck)
    local o = L.origin or { 0, 0 }
    local x, z = o[1], (hall.z0 + hall.z1) / 2 + o[2]
    frame.x, frame.y, frame.z = frame.x + x * c + z * s, frame.y + interior.dock(docked).rise + L.level, frame.z - x * s + z * c
  elseif docked then
    local ramp, spawn = fixture(interior.deck(d.kind, at), "ramp", docked), interior.layout(docked).spawn
    local x, z = ramp[2] - spawn[1], ramp[3] + 2 - spawn[2]
    frame.y = frame.y + ramp.gate
    frame.x, frame.z = frame.x + x * c + z * s, frame.z - x * s + z * c
  end
  return frame
end

-- A walk saved on a layout built differently since (the Jump Ship's old corridor and its seventeen decks) is put at its
-- deck's spawn, on a deck that exists (after loading a game): never inside a wall.
function chain.settle_walk()
  local w = chain.state().walk
  if not w then return end
  local kind = chain.walk_kind(w)
  local decks = interior.layout(kind).decks
  if w.deck and decks and w.deck > #decks then w.deck = nil end
  local layout = chain.walk_layout(w)
  if interior.free(layout, w.x, w.z, function() return true end) then return end
  w.x, w.z, w.ride, w.lift = layout.spawn[1], layout.spawn[2], nil, nil
end

-- Where the Commander's eyes are on foot inside doll d (walk w): in the deck's frame, or between two decks' frames as
-- a lift carries them (eased, as its ride goes). Returns the point and the frame's yaw (presentation).
function chain.walk_eye(d, w)
  local frame = chain.interior_frame(d, w.docked, w.deck)
  local p = chain.frame_point(frame, w.x, interior.EYE, w.z)
  local l = w.lift
  if l then
    local pts = chain.lift_path(d, w)
    local lens, total = {}, 0
    for i = 2, #pts do
      local a, b = pts[i - 1], pts[i]
      lens[i] = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
      total = total + lens[i]
    end
    local left = l.d / l.D * total -- (eased along the way as its ride goes)
    for i = 2, #pts do
      local a, b = pts[i - 1], pts[i]
      if left <= lens[i] or i == #pts then
        local s = lens[i] > 0 and math.min(1, left / lens[i]) or 1
        return { a[1] + (b[1] - a[1]) * s, a[2] + (b[2] - a[2]) * s, a[3] + (b[3] - a[3]) * s }, frame.yaw
      end
      left = left - lens[i]
    end
  end
  return p, frame.yaw
end

-- The boarding lift at ramp f of walk w's deck, between the hangar floor and the docked doll's door: up into it, or down
-- out of it. Either way the ride is the hangar's (w.docked nil: its hall and the doll standing in it are seen); board: the
-- kind boarded at its end. No ride takes longer than about 10 s, the Jump Ship's 38 km 20 s.
local function boarding(d, w, f, up)
  local D = math.abs(f.gate)
  local T = D > 10000 and 20 or 10
  local top = math.max(3, D / (0.8 * T))
  local l = { to = w.deck or 1, x = f[2], z = f[3] + 1.5, fx = w.x, fz = w.z, d = 0, D = D, v = 0, accel = top / (0.2 * T), top = top,
    of = f.kind, shaft = { f[2], f[3], up and 0 or f.gate, up and f.gate or 0 } }
  if up then
    local inner = interior.layout(f.kind) -- (into it: a hull-true doll on its own main deck, else the parent's deck kept)
    l.board, l.x, l.z = f.kind, inner.spawn[1], inner.spawn[2]
    if inner.hull_true then l.to = 1 end
  end
  w.lift = l
  sim.emit("lift", { position = { d.x, d.y, d.z }, deck = l.to, strength = 0.4 })
end

-- The way a lift carries the Commander (walk w in doll d), as eye points in the range's frame: from where they got in
-- to where they get out, by an express lift's shaft (its via: level on the deck it leaves, then straight).
function chain.lift_path(d, w)
  local l = w.lift
  if l.shaft then -- (a boarding lift: straight up or down at its ramp)
    local f, s = chain.interior_frame(d, nil, w.deck), l.shaft
    return { chain.frame_point(f, s[1], interior.EYE + s[3], s[2]), chain.frame_point(f, s[1], interior.EYE + s[4], s[2]) }
  end
  local fa, fb = chain.interior_frame(d, w.docked, w.deck), chain.interior_frame(d, w.docked, l.to)
  local pts = { chain.frame_point(fa, w.x, interior.EYE, w.z) }
  if l.via then
    local kind = chain.walk_kind(w)
    local oa, ob = interior.deck(kind, w.deck).origin or { 0, 0 }, interior.deck(kind, l.to).origin or { 0, 0 }
    pts[2] = chain.frame_point(fa, l.via[1] - oa[1], interior.EYE, l.via[2] - oa[2])
    pts[3] = chain.frame_point(fb, l.via[1] - ob[1], interior.EYE, l.via[2] - ob[2])
  end
  pts[#pts + 1] = chain.frame_point(fb, l.x, interior.EYE, l.z)
  return pts
end

-- A point of an interior frame in the range's frame, and the frame as a column-major matrix.
function chain.frame_point(f, x, y, z)
  local c, s = fk.math.cos(f.yaw), fk.math.sin(f.yaw)
  return { f.x + x * c + z * s, f.y + y, f.z - x * s + z * c }
end

function chain.frame_matrix(f)
  local c, s = math.cos(f.yaw), math.sin(f.yaw)
  return { c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, f.x, f.y, f.z, 1 }
end

-- The visor's readout while riding (fix-jump-ship-scale: a sense of speed): the speed and how far there is to go, or
-- nil on foot. Walk w.
function chain.ride_readout(w)
  local function dist(m) return m >= 1000 and string.format("%.1f KM", m / 1000) or string.format("%.0f M", m) end
  if w and w.ride and w.ride.v then
    local r = w.ride
    return S("hint.ride", r.v, dist(math.sqrt((r[1] - w.x) ^ 2 + (r[2] - w.z) ^ 2)), (r.stop or ""):upper())
  elseif w and w.lift then
    return S("hint.ride_lift", w.lift.v, dist(w.lift.D - w.lift.d))
  end
end

-- What the use command would do now (presentation: the hint on the visor), or nil.
-- What else the hand can do on foot (other modules: talking, pylons, recovering a stolen doll): {hint = function()
-- -> text or nil, act = function()}, asked in order before entering the doll.
chain.hands = {}
-- What the hand does aboard, before the rooms' fixtures (crews: talking): {hint = function(walk) -> text or nil,
-- act = function(walk, args) -> true when it acted}. args: the use command's (the person the Commander faces).
chain.walk_hands = {}
-- What the rooms' fixtures do (living.lua): {[kind] = {hint = function(doll, fixture) -> text or nil, act = function(doll, fixture)}}.
chain.fixtures = {}

local function hand()
  if chain.current().kind ~= "exosuit" or chain.state().walk then return nil end
  for _, h in ipairs(chain.hands) do
    local text = h.hint()
    if text then return h, text end
  end
end

function chain.use_hint()
  local s = chain.state()
  local w, c = s.walk, chain.current()
  local _, extra = hand()
  if extra then return extra end
  if not w then
    if c.kind == "exosuit" then
      local p = c.parent and chain.find(c.parent)
      return p and linked(c, p) and here(p) and S("hint.enter", label(p.kind)) or nil
    end
    return S("hint.stand")
  end
  if w.lift then -- (an express lift: how high it has carried them, over the deck it left)
    if not w.lift.via and not w.lift.shaft then return S("hint.on_lift") end
    local d = chain.find(w.doll)
    local pts = chain.lift_path(d, w)
    local up = chain.walk_eye(d, w)[2] - math.min(pts[1][2], pts[#pts][2]) -- (over the lower deck, both ways)
    return S("hint.on_express", up / 1000)
  end
  for _, h in ipairs(chain.walk_hands) do
    local text = h.hint(w)
    if text then return text end
  end
  local kind, layout = chain.walk_kind(w), chain.walk_layout(w)
  local f = interior.near(layout, w.x, w.z, w.docked ~= nil)
  if not f then return nil end
  local d = chain.find(w.doll)
  if f[1] == "door" and (chain.sealed(kind) or chain.locked and chain.locked(kind, f.name)) then return S("hint.sealed", f.name:upper())
  elseif f[1] == "door" then return S(door_open(kind, w.deck)(f.name) and "hint.close_door" or "hint.open_door", f.name:upper())
  elseif f[1] == "lift" and f.to then return S("hint.lift_to", interior.deck(kind, f.to).name:upper())
  elseif f[1] == "lift" then
    local to = (w.deck or 1) + f.dir
    if to < 1 or to > interior.decks(kind) then return nil end
    return S(f.dir < 0 and "hint.lift_up" or "hint.lift_down", to == 1 and S("hint.main_deck") or S("hint.deck", to, interior.deck(kind, to).theme:upper()))
  elseif f[1] == "seat" then return w.docked and S("hint.launch", label(w.docked)) or S("hint.controls")
  elseif f[1] == "ramp" then return (d.hold[f.kind] or 0) >= (f.bay or 1) and not (w.docked and not own_decks(w)) and S("hint.board", label(f.kind)) or nil
  elseif f[1] == "status" then
    return S((d.hold.space_station or 0) >= f.bay and "hint.station_ready" or "hint.station_out", f.bay)
  elseif f[1] == "exit" then return S("hint.ramp")
  elseif f[1] == "suit" then return (d.hold.exosuit or 0) > 0 and S("hint.suit") or nil
  elseif f[1] == "tram" then
    if w.ride then return S("hint.on_tram") end
    return #interior.line_stops(layout, f) > 2 and S("hint.tram_choose") or S("hint.tram", interior.next_stop(layout, f).stop:upper())
  elseif chain.fixtures[f[1]] and not w.docked then return chain.fixtures[f[1]].hint(d, f) -- (living.lua: the rooms' fixtures)
  end
end

-- The use command: what the Commander's hand does where the Commander is.
-- On the tram from stop f to stop to, on foot at f (a line with a profile: up to speed and down again; else the old pace).
function chain.ride(f, to)
  local w = chain.state().walk
  local d = chain.find(w.doll)
  w.ride = { to[2], to[3], math.sqrt((to[2] - w.x) * (to[2] - w.x) + (to[3] - w.z) * (to[3] - w.z)), accel = f.accel, top = f.top,
    v = f.accel and 0 or nil, line = f.line, stop = to.stop }
  sim.emit("tram", { position = { d.x, d.y, d.z }, strength = 0.4 })
end

function chain.use(args)
  local s = chain.state()
  local w, c = s.walk, chain.current()
  local h = hand()
  if h then return h.act() end
  if not w then
    if c.kind == "exosuit" then -- out of the suit into its doll, through the suit bay (the suit goes into the hold)
      local p = c.parent and chain.find(c.parent)
      if not p or not linked(c, p) or not here(p) then return end
      for i, o in ipairs(s.dolls) do
        if o == c then table.remove(s.dolls, i) break end
      end
      p.hold.exosuit = (p.hold.exosuit or 0) + 1
      local f = fixture(interior.layout(p.kind), "suit") or { 0, 0, 2 }
      s.at, s.walk = p.id, { doll = p.id, x = f[2] - (f[2] > 0 and 1.2 or -1.2), z = f[3] } -- (towards the door)
      sim.emit("board", { position = { p.x, p.y, p.z }, kind = p.kind, id = p.id, strength = 0.6 })
    else -- up from the seat, onto the bridge
      local f, deck = interior.find(c.kind, "seat")
      s.walk = { doll = c.id, x = f[2], z = f[3], deck = deck }
    end
    return
  end
  if w.lift then return end -- (in a lift: the hand rests until it stops)
  for _, h in ipairs(chain.walk_hands) do
    if h.act(w, args) then return end
  end
  local kind = chain.walk_kind(w)
  local layout = chain.walk_layout(w)
  local f = interior.near(layout, w.x, w.z, w.docked ~= nil)
  if not f then return end
  local d = chain.find(w.doll)
  if f[1] == "lift" and f.to and (not w.docked or own_decks(w)) then -- a ride to its deck, out beside the lift that comes back
    local from = w.deck or 1
    local a, b = interior.deck(kind, from), interior.deck(kind, f.to)
    for _, g in ipairs(b.fixtures) do
      if g[1] == "lift" and g.to == from then
        local oa, ob = a.origin or { 0, 0 }, b.origin or { 0, 0 } -- (the shaft's length in the doll's own frame)
        local via = f.via or g.via -- (an express lift: level to its shaft's foot on the lower deck, then straight)
        local pts = { { oa[1] + f[2], a.level, oa[2] + f[3] }, { ob[1] + g[2], b.level, ob[2] + g[3] } }
        if via then table.insert(pts, 2, { via[1], a.level, via[2] }) table.insert(pts, 3, { via[1], b.level, via[2] }) end
        local D = 0
        for i = 2, #pts do
          local p, q = pts[i - 1], pts[i]
          D = D + math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2 + (q[3] - p[3]) ^ 2)
        end
        D = math.max(1, D)
        local accel, top = chain.lift_profile(D)
        w.lift = { to = f.to, x = g[2] - (g[2] > 0 and 1.2 or -1.2), z = g[3], fx = w.x, fz = w.z, d = 0, D = D, v = 0, accel = accel, top = top, via = via }
      end
    end
    sim.emit("lift", { position = { d.x, d.y, d.z }, deck = f.to, strength = 0.4 })
  elseif f[1] == "lift" and not w.docked then -- up or down a deck, out beside the same lift car there
    local to = (w.deck or 1) + f.dir
    if to < 1 or to > interior.decks(kind) then return end
    for _, g in ipairs(interior.deck(kind, to).fixtures) do
      if g[1] == "lift" and g.dir == f.dir then w.deck, w.x, w.z = to > 1 and to or nil, g[2] - (g[2] > 0 and 1 or -1), g[3] end
    end
    sim.emit("lift", { position = { d.x, d.y, d.z }, deck = to, strength = 0.4 })
  elseif f[1] == "door" then
    if chain.sealed(kind) or chain.locked and chain.locked(kind, f.name) then return end -- (story/ending.lua: the carving, sealed)
    s.doors = s.doors or {}
    local key = door_key(kind, w.deck, f.name)
    for _, r in ipairs(layout.doors) do -- a door does not shut on the Commander standing in it
      if r.name == f.name and not s.doors[key] and w.x >= r.x0 and w.x <= r.x1 and w.z >= r.z0 and w.z <= r.z1 then return end
    end
    s.doors[key] = not s.doors[key] or nil
    sim.emit("door", { position = { d.x, d.y, d.z }, strength = 0.3 })
  elseif f[1] == "seat" then
    if w.docked then -- at a docked doll's controls: it launches out of the hold, with the Commander at its controls
      local new = chain.deploy_from(d, w.docked)
      if not new then return end
      s.at, s.walk = new.id, nil
    else
      s.walk = nil -- at the controls
    end
  elseif f[1] == "ramp" and (d.hold[f.kind] or 0) >= (f.bay or 1) and not w.docked then
    boarding(d, w, f, true)
  elseif f[1] == "exit" and w.docked then
    local at = not own_decks(w) and w.deck or nil -- (the parent's deck its ramp is on)
    local ramp = fixture(interior.deck(d.kind, at), "ramp", w.docked)
    s.walk = { doll = d.id, x = ramp[2], z = ramp[3] + 1.5, deck = at }
    boarding(d, s.walk, ramp, false)
  elseif f[1] == "tram" and not w.ride then -- (interior-transit: the hangars are kilometres long)
    if #interior.line_stops(layout, f) > 2 then require("dialogue").menu("tram", "stops", { line = f.line, from = f.stop })
    else chain.ride(f, interior.next_stop(layout, f)) end
  elseif f[1] == "status" then -- a station's status read at its platform: the console answers
    sim.emit("inspect", { position = { d.x, d.y, d.z }, bay = f.bay, strength = 0.2 })
  elseif f[1] == "suit" and not w.docked then -- the Exosuit goes on: out beside the doll, on foot
    local exo = chain.deploy_from(d, "exosuit")
    if exo then s.at, s.walk = exo.id, nil end
  elseif chain.fixtures[f[1]] and not w.docked then chain.fixtures[f[1]].act(d, f)
  end
end

-- Each tick: the doll the Commander steers moves; the Exosuit's place follows the suit; on another world (world_key), the dolls on the ground stand on its
-- ground.
-- shortcut: the whole chain goes along with a jump; stations staying behind in their systems come with the teleport
-- network (M6).
function chain.tick(world_key)
  local s, state = chain.suit(), chain.state()
  local current = chain.current()
  walk_tick(sim.dt)
  local moved_on = state.world ~= world_key and state.world ~= nil
  if moved_on and current.kind == "jump_ship" then current.system = require("universe").state().seed end -- it jumped
  steer(current, sim.dt)
  for _, d in ipairs(state.dolls) do -- dolls on autopilot go on without the Commander; orbits go round anyway
    local ctl = dolls.by_id[d.kind].controller
    local piloted = d.drive and state.pilots and (function() for _, id in pairs(state.pilots) do if id == d.id then return true end end end)()
    if d ~= current and here(d) and (d.auto or piloted or ctl and ctl.kind == "orbit") then steer(d, sim.dt) end
  end
  local moved = state.world ~= world_key
  state.world = world_key
  for _, d in ipairs(state.dolls) do
    if d.kind == "exosuit" and here(d) then d.x, d.y, d.z = s.x, s.y, s.z
    elseif moved and here(d) and dolls.by_id[d.kind].place == "ground" then d.y = chain.ground(d.x, d.z) end
    solid(d)
  end
end

-- How far the seat bobs with a legged doll's stride (presentation; metres up), 0 for others.
function chain.bob(d)
  local ctl = dolls.by_id[d.kind].controller
  if not ctl or ctl.kind ~= "legged" or math.abs(d.speed or 0) < 0.01 then return 0 end
  return math.min(1.2, dolls.by_id[d.kind].size_m * 0.004) * math.abs(fk.math.sin((d.stride or 0) / ctl.stride * math.pi))
end

-- The seat's sway (presentation): the cabin rolls into turns (flying dolls bank harder) and pitches as the doll speeds
-- up or brakes, eased so it lags the doll a little. state: kept between frames. Returns roll, pitch (radians).
function chain.sway(state, d, dt)
  local ctl = dolls.by_id[d.kind].controller
  local yaw_rate, accel = 0, 0
  if state.id == d.id and dt > 0 then yaw_rate, accel = (d.yaw - state.yaw) / dt, (d.speed - state.speed) / dt end
  state.id, state.yaw, state.speed = d.id, d.yaw or 0, d.speed or 0
  if not ctl or ctl.kind == "fixed" then yaw_rate, accel = 0, 0 end
  local bank = ctl and ctl.kind == "flight" and 2.5 or 0.6
  local roll = math.max(-0.35, math.min(0.35, yaw_rate * bank))
  local pitch = ctl and ctl.speed and math.max(-0.12, math.min(0.12, -accel / ctl.speed * 4)) or 0
  local k = math.min(1, dt * 3)
  state.roll = (state.roll or 0) + (roll - (state.roll or 0)) * k
  state.pitch = (state.pitch or 0) + (pitch - (state.pitch or 0)) * k
  return state.roll, state.pitch
end

-- How loud a doll's engines run (presentation, 0..1): flying dolls by their speed, others none.
function chain.engine(d)
  local ctl = dolls.by_id[d.kind].controller
  if not ctl or ctl.kind ~= "flight" then return 0 end
  return math.min(1, 0.25 + 0.75 * math.abs(d.speed or 0) / ctl.speed)
end

-- Where the Commander's eye is when seated in doll d (its seat; the Exosuit's is drawn by main.lua).
function chain.seat(d)
  local def = dolls.by_id[d.kind]
  local sx, sz, c, s = def.seat[1] * def.size_m, def.seat[3] * def.size_m, fk.math.cos(d.yaw or 0), fk.math.sin(d.yaw or 0)
  local low = def.cockpit and require("dolls.cockpit").FLOOR - require("dolls.cockpit").EYE or 0 -- (a seated person's eye, under the seat point)
  return { d.x + sx * c + sz * s, d.y + def.seat[2] * def.size_m - low, d.z - sx * s + sz * c }
end

-- The doll's turn about the vertical (radians; 0 faces +z) as a column-major matrix at its place.
function chain.matrix(d, y_offset)
  local c, s = math.cos(d.yaw or 0), math.sin(d.yaw or 0)
  return { c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, d.x, d.y + (y_offset or 0), d.z, 1 }
end

chain.EMERGE = 3 -- seconds a newly deployed doll takes to ease out of its parent (presentation)

-- A carrier whose upper half lifts for its cargo (def.lid; presentation). The way out, in seconds: the lid lifts with
-- the cargo under it (LID), the cargo leaves over the engines (OVER), and goes to its place while the lid shuts (LID).
-- Coming aboard is the same way back.
chain.LID, chain.OVER = 4, 4
local PASSING = 2 * chain.LID + chain.OVER

local function eased(k)
  k = math.max(0, math.min(1, k))
  return k * k * (3 - 2 * k)
end

-- How far along the way out (0 in the hold, PASSING out and shut) what passes carrier p's lid is, or nil.
local function passing(state, p, now)
  local w = state.passing and state.passing[p.id]
  if not w then return nil end
  local t = math.max(0, math.min(PASSING, now - w.at))
  return w.back and PASSING - t or t, w
end

-- Cargo d starts on its way out of carrier p, or back into it: from where it is, if it was still on its way.
local function pass(state, p, d, back, now)
  local t = passing(state, p, now)
  if not t or t <= 0 or t >= PASSING then t = back and PASSING or 0 end
  state.passing = state.passing or {}
  state.passing[p.id] = { doll = d, back = back, at = now - (back and PASSING - t or t) }
end

-- A doll was taken aboard at presentation time now (the recall event): it is seen to fly in, if its carrier has a lid.
function chain.taken(state, e, now)
  local p = chain.find(e.into)
  if not p or not dolls.by_id[p.kind].lid then return end
  pass(state, p, { id = e.id, kind = e.kind, x = e.position[1], y = e.position[2], z = e.position[3], yaw = e.yaw, hold = {}, system = p.system }, true, now)
end

-- How far carrier p's lid is up (0 to 1).
function chain.lid(state, p, now)
  local t = passing(state, p, now)
  return t and eased(math.min(t, PASSING - t) / chain.LID) or 0
end

-- Where cargo d is, t seconds along its way out of carrier p.
local function lifted(p, d, t)
  local lid = dolls.by_id[p.kind].lid
  local up, over, down = eased(t / chain.LID), eased((t - chain.LID) / chain.OVER), eased((t - chain.LID - chain.OVER) / chain.LID)
  local y, turn = p.y + lid.hold + (lid.over - lid.hold) * up, ((d.yaw or 0) - (p.yaw or 0) + math.pi) % (2 * math.pi) - math.pi
  return { x = p.x + (d.x - p.x) * over, y = y + (d.y - y) * down, z = p.z + (d.z - p.z) * over, yaw = (p.yaw or 0) + turn * over }
end

-- Where doll d is drawn at presentation time now: easing out of its parent for chain.EMERGE seconds after it first
-- appears (a deploy), or through its carrier's lid, else where it is.
local function shown(state, d, now)
  local e = state.emerging[d.id]
  if not e then
    local p = state.started and d.parent and chain.find(d.parent)
    e = { from = p and { p.x, p.y, p.z } or false, at = now }
    state.emerging[d.id] = e
    if e.from and dolls.by_id[p.kind].lid and dolls.by_id[p.kind].carries[d.kind] then pass(state, p, d, false, now) end
  end
  for id, w in pairs(state.passing or {}) do
    local p = w.doll.id == d.id and chain.find(id)
    local t = p and passing(state, p, now)
    if t and t < PASSING and d.id ~= chain.state().at then return lifted(p, d, t) end -- (the Commander in it sees it out)
  end
  local k = e.from and math.min(1, (now - e.at) / chain.EMERGE) or 1
  if k >= 1 then return d end
  k = k * k * (3 - 2 * k)
  return { x = e.from[1] + (d.x - e.from[1]) * k, y = e.from[2] + (d.y - e.from[2]) * k,
    z = e.from[3] + (d.z - e.from[3]) * k, yaw = d.yaw }
end

chain.UNFOLD = 6 -- seconds a deployed doll with folding parts takes to unfold them, once out (presentation)

-- How far doll d's folding parts are out (doll-nesting spec): folded in its parent, they open after it has eased out.
function chain.unfolded(state, d, now)
  local def, e = dolls.by_id[d.kind], state.emerging[d.id]
  if not def.folded or not (e and e.from) then return 1 end
  local k = math.max(0, math.min(1, (now - e.at - chain.EMERGE) / chain.UNFOLD))
  return def.folded + (1 - def.folded) * k * k * (3 - 2 * k)
end

-- A kind's meshes (built once): its body and its lights, its folding parts and their lights (false: none). A doll with a
-- model needs only the parts marked keep, which the model leaves to them.
local function meshes(state, kind)
  if state.meshes[kind] == nil then
    local def = dolls.by_id[kind]
    local parts = def.hull
    if def.model then
      parts = {}
      for _, p in ipairs(def.hull) do if p.keep then parts[#parts + 1] = p end end
    end
    local function make(which, fold)
      local m = hull.build(parts, def.size_m, which, fold)
      return #m.indices > 0 and fk.gfx.mesh(m) or false
    end
    state.meshes[kind] = { body = make(nil, false), lights = make("glow", false), fold = make(nil, true), fold_lights = make("glow", true) }
  end
  return state.meshes[kind]
end

local LAID = { 1, 0, 0, 0, 0, 0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1 } -- turn = "y_to_z": along the ship

-- Draws doll def's hull, or its model in pose, at matrix m (slice: its depth slice, the planetary one by default) and
-- what rides in its open bays, as many as hold says (presentation). From within (within: where the eye is), its back faces
-- are culled and it is drawn in the local slice too, with the bays near the eye: the planetary one starts 400 m out.
function chain.draw_hull(state, def, m, hold, within, slice, pose)
  local cull = within and true or false
  state.meshes, state.stowed = state.meshes or {}, state.stowed or {}
  local ms = meshes(state, def.id)
  local slices = cull and { slice or "planetary", "local" } or { slice or "planetary" }
  for _, sl in ipairs(slices) do
    if def.model then fk.gfx.draw(fk.gfx.model(def.model), m, { pose = pose, slice = sl, cull = cull }) end
    if ms.body then fk.gfx.draw(ms.body, m, { roughness = def.roughness or 0.6, metalness = def.metalness or 0, slice = sl, cull = cull }) end
    if ms.lights then fk.gfx.draw(ms.lights, m, { roughness = 0.3, emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, slice = sl, cull = cull }) end
  end
  for kind, bay in pairs(def.bays or {}) do -- what rides in open bays: a draw for each (instanced meshes do not show
    -- in the planetary slice, so the racks looked empty from outside and from the Crown)
    local count = math.min(hold[kind] or 0, #bay.at)
    if bay.shown and count > 0 then
      local key = def.id .. "/" .. kind
      local st = state.stowed[key] or {}
      state.stowed[key], st.count = st, count
      local inner = dolls.by_id[kind]
      if inner.model then st.rig = st.rig or rig.stowed(inner, true)
      elseif not st.body then
        st.body = fk.gfx.mesh(hull.stowed(inner, nil, bay.turn))
        st.lights = fk.gfx.mesh(hull.stowed(inner, "glow", bay.turn))
        st.solid = { roughness = inner.roughness or 0.6, metalness = inner.metalness or 0 }
      end
      for i = 1, count do
        local at = bay.at[i]
        local mi = mat4.multiply(m, mat4.translation(at[1] * def.size_m, at[2] * def.size_m, at[3] * def.size_m))
        if st.rig and bay.turn then mi = mat4.multiply(mi, LAID) end
        local near = within and (mi[13] - within[1]) ^ 2 + (mi[14] - within[2]) ^ 2 + (mi[15] - within[3]) ^ 2 < (inner.size_m * 0.75 + 400) ^ 2
        for _, sl in ipairs(near and slices or { slices[1] }) do
          if st.rig then fk.gfx.draw(st.rig.model, mi, { pose = st.rig.pose, slice = sl })
          else
            fk.gfx.draw(st.body, mi, { roughness = st.solid.roughness, metalness = st.solid.metalness, slice = sl })
            fk.gfx.draw(st.lights, mi, { roughness = 0.3, emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, slice = sl })
          end
        end
      end
    end
  end
end

-- Draws every doll out in the world but the Exosuit (presentation): hulls built once per kind, in the depth slice
-- their distance from the eye needs; a newly deployed one eases out of its parent (now: presentation time) and then
-- unfolds; dolls riding in open bays (the Jump Ship's racks) are drawn folded in them.
function chain.draw(state, eye, now)
  state.meshes, state.emerging, state.stowed, now = state.meshes or {}, state.emerging or {}, state.stowed or {}, now or 0
  local n, walk, nearest = 0, not state.outside and chain.state().walk, math.huge
  local list = {}
  for i, d in ipairs(chain.state().dolls) do list[i] = d end
  for id, w in pairs(state.passing or {}) do -- (what is still on its way back into its carrier is no doll out any more)
    local p = w.back and chain.find(id)
    if p and passing(state, p, now) > 0 and not chain.find(w.doll.id) then list[#list + 1] = w.doll end
  end
  for _, real in ipairs(list) do
    local d = shown(state, real, now)
    local within = walk and walk.doll == real.id -- (inside it: its rooms instead, or its hull seen from within)
    local seated = not walk and real.id == chain.state().at and dolls.by_id[real.kind].seat_within -- (a seat inside its hull)
    local closed = within and not own_decks(walk) and interior.deck(real.kind, walk.deck).closed -- (a deck with no way to see out)
    local seen = within and interior.layout(real.kind).hull_true and not closed or seated
    if real.kind ~= "exosuit" and here(real) and (not within or seen) then
      local def, ms = dolls.by_id[real.kind], meshes(state, real.kind)
      local dx, dy, dz = d.x - eye[1], d.y - eye[2], d.z - eye[3]
      local far = math.sqrt(dx * dx + dy * dy + dz * dz)
      -- the local slice reaches 400 m: a doll goes there only if all of it is nearer
      local slice = far + def.size_m * 0.75 < 400 and "local" or far < 2e7 and "planetary" or "celestial"
      -- (a doll the eye is in, from its seat, leaves the slice alone; the drone, out at 1.8 sizes, pulls it in)
      if slice == "planetary" and (not seen or far > def.size_m * 0.75) then nearest = math.min(nearest, far - def.size_m * 0.75) end
      local m, pose = chain.matrix(d, -0.05), nil
      if def.model then
        state.rigs = state.rigs or {}
        state.rigs[def.id] = state.rigs[def.id] or rig.new(def)
        local seat = chain.seat(real)
        local in_cab = real.id == chain.state().at and math.abs(eye[1] - seat[1]) + math.abs(eye[2] - seat[2]) + math.abs(eye[3] - seat[3]) < 10
        local up
        pose, up = rig.pose(state.rigs[def.id], d, in_cab, chain.ground, chain.unfolded(state, real, now), chain.lid(state, real, now))
        m[14] = m[14] + up
      end
      chain.draw_hull(state, def, m, real.hold, seen and eye, slice, pose)
      if ms.fold then
        local k = chain.unfolded(state, real, now)
        local f = { m[1] * k, m[2] * k, m[3] * k, 0, m[5], m[6], m[7], 0, m[9] * k, m[10] * k, m[11] * k, 0, m[13], m[14], m[15], 1 }
        fk.gfx.draw(ms.fold, f, { roughness = def.roughness or 0.6, metalness = def.metalness or 0, slice = slice })
        if ms.fold_lights then fk.gfx.draw(ms.fold_lights, f, { roughness = 0.3, emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, slice = slice }) end
      end
      n = n + 1
    end
  end
  if nearest < math.huge then -- the planetary slice starts where the ground is (terrain.lua): pulled in to the nearest doll in it
    local frames = require("fk.frames")
    fk.gfx.slices({ planetary = { math.max(frames.LOCAL_FAR, nearest * 0.5), frames.PLANETARY[2] } })
  end
  state.started = true -- dolls that appear from now on were deployed
  return n
end

return chain

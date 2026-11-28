-- Co-op (co-op spec, docs/COOP.md): lockstep over the relay. Every game runs the same deterministic simulation and only
-- the players' commands travel: each player's commands for a tick are sent ahead (DELAY ticks), and a tick runs only
-- once every player's batch for it has arrived, all applied in the order of the players' numbers, each with its
-- `player`. Player 1 is the Commander; the others take the controls of other dolls (chain.lua: co-pilots).
-- Messages (lines): "hello" (sent once the link is open), and from the relay "welcome <n>", "join <n>", "leave <n>";
-- between players "t <tick> <player> <commands>" (the commands encoded like a save, on one line).
local sim = require("fk.sim")
local save = require("fk.save")

local net = { DELAY = 6, PLAYERS = 2 }
net.COPILOT = { drive = true, pilot = true } -- what players other than the Commander may do (anything else is dropped)

local HEADER = "-- fukuruma save\n"

-- Starts co-op over link {send(line) -> bool, poll() -> {lines}, status() -> "connecting" | "open" | "closed"}:
-- fk.net's link, or a fake one in tests.
function net.start(link)
  net.link, net.me, net.players, net.batches, net.outbox = link, nil, {}, {}, {}
  net.sent_until, net.said_hello = net.DELAY - 1, false
  sim.gate = net.gate
end

function net.stop()
  if net.link and net.link.close then net.link:close() end
  net.link, sim.gate = nil, nil
end

function net.active() return net.link ~= nil end

-- A local command: into the next batch sent (instead of straight to the simulation).
function net.send(name, args) net.outbox[#net.outbox + 1] = { name, args or {} } end

local function encode(cmds) return (save.encode(cmds):sub(#HEADER + 1):gsub("\n", " ")) end
local function decode(text)
  local ok, value = pcall(save.decode, HEADER .. text)
  return ok and type(value) == "table" and value or nil
end

-- Each frame: reads what came in.
function net.update()
  if not net.link then return end
  local status = net.link:status()
  if status == "open" and not net.said_hello then net.said_hello = net.link:send("hello") end
  for _, line in ipairs(net.link:poll()) do
    local word, rest = line:match("^(%S+)%s*(.*)$")
    if word == "welcome" then
      net.me = tonumber(rest)
      net.players[net.me] = true
    elseif word == "join" then net.players[tonumber(rest)] = true
    elseif word == "leave" then net.players[tonumber(rest)] = nil
    elseif word == "t" then
      local tick, player, payload = rest:match("^(%d+) (%d+) (.*)$")
      local cmds = payload and decode(payload)
      if cmds then
        tick, player = tonumber(tick), tonumber(player)
        net.batches[tick] = net.batches[tick] or {}
        net.batches[tick][player] = cmds
      end
    end
  end
end

-- How many players are in.
function net.count()
  local n = 0
  for _ in pairs(net.players) do n = n + 1 end
  return n
end

-- sim.step's gate: whether tick may run now; when it may, its commands are queued first.
function net.gate(tick)
  net.update()
  if not net.me or net.count() < net.PLAYERS then return false end -- (waiting for the others)
  while net.sent_until < tick + net.DELAY do -- our batches up to DELAY ahead: the outbox goes into the latest
    net.sent_until = net.sent_until + 1
    local cmds = net.sent_until == tick + net.DELAY and net.outbox or {}
    if cmds == net.outbox then net.outbox = {} end
    net.batches[net.sent_until] = net.batches[net.sent_until] or {}
    net.batches[net.sent_until][net.me] = cmds
    net.link:send(string.format("t %d %d %s", net.sent_until, net.me, encode(cmds)))
  end
  if tick >= net.DELAY then
    for p in pairs(net.players) do
      if not (net.batches[tick] and net.batches[tick][p]) then return false end
    end
  end
  local order = {}
  for p in pairs(net.players) do order[#order + 1] = p end
  table.sort(order)
  for _, p in ipairs(order) do
    for _, c in ipairs(net.batches[tick] and net.batches[tick][p] or {}) do
      if type(c) == "table" and type(c[1]) == "string" and type(c[2]) == "table" and sim.handled(c[1]) and (p == 1 or net.COPILOT[c[1]]) then
        local args = c[2]
        args.player = p
        sim.send(c[1], args)
      end
    end
  end
  net.batches[tick] = nil
  return true
end

return net

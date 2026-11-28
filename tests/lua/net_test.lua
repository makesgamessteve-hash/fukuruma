-- net.lua and fk.net (co-op spec): the lockstep over a link, the co-pilot's doll, and the link itself.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local net = require("net")
local save = require("fk.save")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

-- A link to nowhere: what is sent is kept; what the test pushes comes back from poll.
local function fake()
  local link = { sent = {}, inbox = {} }
  function link:status() return "open" end
  function link:send(line) self.sent[#self.sent + 1] = line return true end
  function link:poll() local lines = self.inbox self.inbox = {} return lines end
  return link
end

local function batch(tick, player, cmds)
  return string.format("t %d %d %s", tick, player, (save.encode(cmds):sub(#"-- fukuruma save\n" + 1):gsub("\n", " ")))
end

return {
  ["lockstep: ticks wait for every player's commands, applied in order; co-pilots only steer"] = function()
    start()
    local link = fake()
    net.start(link)
    local tick = sim.tick
    assert(sim.step(game) == false and sim.tick == tick, "nobody yet: the tick waits")
    link.inbox = { "welcome 1" }
    assert(sim.step(game) == false and link.sent[1] == "hello", "alone: it waits for the other player")
    link.inbox = { "join 2" }
    net.send("scan", {})
    sim.step(game)
    assert(sim.tick == tick + 1, "both in: the first ticks need nobody's commands")
    local mine
    for _, line in ipairs(link.sent) do if line:find("^t %d+ 1 ") and line:find("scan", 1, true) then mine = line end end
    assert(mine, "our commands went out, DELAY ticks ahead")
    for _ = 1, net.DELAY do sim.step(game) end
    local held = sim.tick
    sim.step(game)
    assert(sim.tick == held, "the other player's batch has not come: held")
    local d -- the co-pilot takes a doll and steers it; a "use" from them is dropped, and an unknown command too
    link.inbox = { batch(held, 2, { { "pilot", {} }, { "use", {} }, { "nothing_like_this", {} } }), "t 999 2 {{{broken" }
    sim.step(game)
    d = chain.pilot(2)
    assert(sim.tick == held + 1 and d and d ~= chain.current() and d.kind ~= "exosuit", "the co-pilot is at the controls of another doll")
    link.inbox = { batch(held + 1, 2, { { "drive", { throttle = 1 } } }) }
    sim.step(game)
    assert(d.drive and d.drive.throttle == 1, "and steers it")
    link.inbox = { batch(held + 2, 2, {}), "leave 2" }
    sim.step(game)
    assert(net.count() == 1)
    net.stop()
    assert(not net.active() and sim.gate == nil)
  end,
  ["the link: nothing listening is closed, and says so"] = function()
    assert(fk.net.connect("nonsense") == nil and fk.net.connect(":1") == nil, "bad addresses")
    local link = fk.net.connect("127.0.0.1:1") -- (nothing listens on port 1)
    assert(link)
    for _ = 1, 200 do
      if link:status() == "closed" then break end
    end
    local status = link:status()
    assert(status == "closed" or status == "connecting")
    assert(link:send("x") == false and #link:poll() == 0)
    assert(not pcall(link.send, link, "two\nlines"), "one line at a time")
    link:close()
    assert(link:status() == "closed" and link:send("x") == false and #link:poll() == 0)
  end,
}

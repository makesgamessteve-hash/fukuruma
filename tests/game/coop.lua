-- co-op spec: the game as player 2 over a link standing in for the relay. It waits for the Commander, then the
-- co-pilot takes the controls of another doll (B), sits in its cockpit and steers it; the Commander's commands for
-- each tick arrive as batches and the ticks run only once they have.
local sim = require("fk.sim")
local save = require("fk.save")

local function batch(tick, player, cmds)
  return string.format("t %d %d %s", tick, player, (save.encode(cmds):sub(#"-- fukuruma save\n" + 1):gsub("\n", " ")))
end

return scenario {
  seed = 1,
  timeout_s = 120,
  run = function(t)
    local chain = require("chain")
    local net = require("net")
    local function dolls_place(d) return require("dolls").by_id[d.kind].place end
    t.frames(5)
    local link = { sent = {}, inbox = { "welcome 2" } }
    function link:status() return "open" end
    function link:send(line) self.sent[#self.sent + 1] = line return true end
    function link:poll() local lines = self.inbox self.inbox = {} return lines end
    net.start(link)
    local tick = sim.tick
    t.frames(3)
    t.expect(sim.tick == tick and net.count() == 1, "alone: the game waits for the Commander")
    t.screenshot("coop_waiting")
    link.inbox = { "join 1" }
    local function commander(frames) -- the Commander sends nothing, every tick
      for _ = 1, frames do
        link.inbox[#link.inbox + 1] = batch(sim.tick, 1, {})
        t.frames(1)
      end
    end
    commander(net.DELAY + 1)
    t.expect(sim.tick > tick, "both in: the ticks run")
    t.key("b", true); commander(1); t.key("b", false)
    commander(net.DELAY + 2)
    local d = chain.pilot(2)
    t.expect(d and d ~= chain.current() and d.kind ~= "exosuit" and dolls_place(d) ~= "orbit", "the co-pilot is at the controls of another doll on or over the ground")
    t.key("w", true); commander(net.DELAY + 2); t.key("w", false)
    t.expect(d.drive and (d.drive.throttle or 0) > 0, "and steers it")
    commander(10)
    t.screenshot("coop_copilot")
    net.stop()
  end,
}

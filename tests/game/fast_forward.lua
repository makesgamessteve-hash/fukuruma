-- fast-forward spec: a Drop Ship on autopilot; U to 2x and 4x (four ticks a frame), J to skip (sixteen, the view
-- dimmed), and the arrival drops it back to 1x.
local sim = require("fk.sim")
local chain = require("chain")
local warp = require("warp")

local function find(kind)
  for _, d in ipairs(chain.state().dolls) do
    if d.kind == kind then return d end
  end
end

local function press(t, key)
  t.key(key, true)
  t.frames(1)
  t.key(key, false)
  t.frames(1)
end

return scenario {
  seed = 1,
  timeout_s = 300,
  run = function(t)
    local game = require("game")
    t.frames(2)
    for _ = 1, 3 do
      sim.send("board", { id = chain.up() })
      t.frames(1)
    end
    local drop = find("drop_ship")
    sim.send("board", { id = drop.id })
    t.frames(1)
    press(t, "U")
    t.expect(sim.speed == 1, "no fast-forward before the autopilot")
    sim.send("autopilot", { id = find("space_station").id })
    t.frames(1)
    t.expect(drop.auto, "on autopilot")
    press(t, "U")
    press(t, "U")
    t.expect(sim.speed == 4, "4x")
    local tick = sim.tick
    t.frames(10)
    t.expect(sim.tick - tick == 40, "four ticks a frame: " .. (sim.tick - tick))
    game.helmet.yaw, game.helmet.pitch = 0, 0.2
    t.screenshot("fast_forward_4x")
    press(t, "J")
    t.expect(warp.skipping and sim.speed == 16, "skipping")
    tick = sim.tick
    t.frames(10)
    t.expect(sim.tick - tick == 160, "sixteen ticks a frame")
    t.screenshot("fast_forward_skip")
    for _ = 1, 30000 do -- on to the station, without drawing
      sim.step(game)
      if not drop.auto then break end
    end
    t.frames(1)
    t.expect(drop.auto == nil and sim.speed == 1 and not warp.skipping, "arrived: back to 1x")
  end,
}

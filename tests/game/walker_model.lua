-- doll-models spec: the Walker is drawn from its jointed model; seen from the drone it stands, then walks with its feet
-- on the ground.
local sim = require("fk.sim")
local chain = require("chain")

return scenario {
  seed = 1,
  timeout_s = 200,
  run = function(t)
    local game = require("game")
    t.frames(2)
    sim.send("board", { id = chain.up() })
    game.view = "drone"
    game.drone.yaw, game.drone.pitch = 0.7, 0.12
    t.frames(30)
    t.screenshot("walker_model_stands")
    sim.send("drive", { throttle = 1, turn = 0, lift = 0 })
    t.frames(300)
    local walker = chain.current()
    t.expect(walker.speed > 8, "the Walker walks")
    for _ = 1, 400 do -- to the middle of a step
      if walker.stride > 15 and walker.stride < 17 then break end
      t.frames(1)
      walker = chain.current()
    end
    game.drone.yaw, game.drone.pitch = 1.3, 0.05
    t.frames(2)
    t.screenshot("walker_model_walks")
  end,
}

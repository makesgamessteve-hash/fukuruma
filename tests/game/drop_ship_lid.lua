-- doll-models spec: the Drop Ship's upper half lifts at the belt, and its Continental Explorer goes out and comes back under it.
local sim = require("fk.sim")
local chain = require("chain")

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    t.frames(5)
    local suit, list = chain.current(), chain.state().dolls
    local drop = { id = 900, kind = "drop_ship", x = suit.x, y = suit.y + 12000, z = suit.z + 12000, yaw = 0, speed = 0, hold = { continental_explorer = 1 } }
    list[#list + 1] = drop
    chain.state().at = drop.id
    game.view, game.drone.yaw, game.drone.pitch = "drone", 2.5, 0.3
    t.frames(5)
    local view = game.chain_view
    local function at(seconds, name) -- skips to that long after the lid began to move
      view.passing[drop.id].at = require("fk.feel").time - seconds
      t.frames(3)
      if name then t.screenshot("drop_ship_lid_" .. name) end
    end
    sim.send("deploy", { kind = "continental_explorer" })
    t.frames(2)
    local new = list[#list]
    t.expect(new.kind == "continental_explorer" and drop.hold.continental_explorer == 0, "out")
    at(chain.LID, "open")
    at(chain.LID + chain.OVER * 0.6, "leaving")
    at(2 * chain.LID + chain.OVER)
    t.expect(chain.lid(view, drop, require("fk.feel").time) == 0, "shut behind it")
    sim.send("recall", { id = new.id })
    t.frames(2)
    t.expect(chain.find(new.id) == nil and drop.hold.continental_explorer == 1, "aboard")
    at(chain.LID + chain.OVER * 0.5, "coming_back")
    at(2 * chain.LID + chain.OVER)
    t.expect(chain.lid(view, drop, require("fk.feel").time) == 0, "shut over it")
  end,
}

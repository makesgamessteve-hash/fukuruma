-- cockpits spec (add-detailed-cockpits): the Commander sits in each doll's seat in turn, looks ahead and down at the
-- console, and steers: the controls follow without changing the simulation.
local sim = require("fk.sim")
local chain = require("chain")
local cockpit = require("dolls.cockpit")
local dolls = require("dolls")

return scenario {
  seed = 1,
  timeout_s = 300,
  run = function(t)
    local game = require("game")
    t.frames(2)
    for _, kind in ipairs({ "walker", "land_explorer", "continental_explorer", "drop_ship", "space_station", "jump_ship" }) do
      if kind == "drop_ship" or kind == "space_station" or kind == "jump_ship" then -- (no way up from the ground in a step: seated directly)
        for _, d in ipairs(chain.state().dolls) do if d.kind == kind then chain.state().at = d.id end end
      else
        sim.send("board", { id = chain.up() })
      end
      t.frames(20)
      t.expect(chain.current().kind == kind, "at the " .. kind .. "'s controls")
      game.helmet.yaw, game.helmet.pitch = 0, -0.12
      t.frames(10)
      t.screenshot("cockpit_" .. kind .. "_ahead")
      game.helmet.pitch = -0.75
      t.frames(5)
      t.screenshot("cockpit_" .. kind .. "_console")
      if kind == "walker" or kind == "continental_explorer" then -- steering: the sticks, the yoke and the levers follow
        sim.send("drive", { throttle = 1, turn = 0.8, lift = 0.8 })
        t.frames(30)
        t.screenshot("cockpit_" .. kind .. "_steering")
        local before = sim.hash()
        cockpit.draw(game.cockpits, dolls.by_id[kind], { 0, 0, 0 }, 0, true, chain.current(), 1)
        t.expect(sim.hash() == before, "drawing the cockpit leaves the simulation alone")
        sim.send("drive", { throttle = 0, turn = 0, lift = 0 })
        t.frames(5)
      end
    end
  end,
}

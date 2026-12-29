-- story-start and interior-transit specs: a new game at a Land Explorer's controls on a world of nine planets, its
-- Continental Explorer and the landed Drop Ship in sight; the way up to the next doll seen from a shuttle, the
-- controls resting until it is over; and from the Jump Ship's bridge a cruise to a planet without ground and its station.
local sim = require("fk.sim")

local function press(t, key, frames)
  t.key(key, true) t.frames(1)
  t.key(key, false) t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local universe = require("universe")
    local transit = require("transit")
    t.frames(3)
    game.new_game({ sibling = "mira" })
    local v = universe.view()
    t.expect(#universe.planets(v.sys) == 9 and chain.current().kind == "land_explorer", "nine planets, in the Land Explorer")
    game.helmet.yaw, game.helmet.pitch = 0, 0
    t.frames(20)
    t.screenshot("field_start")
    game.view = "drone"
    t.frames(120)
    t.screenshot("field_start_drone")
    game.view = "helmet"
    t.frames(2)
    press(t, "B", 2)
    t.expect(chain.current().kind == "continental_explorer" and transit.busy(game.transit), "on the way up in the shuttle")
    press(t, "B", 2)
    t.expect(chain.current().kind == "continental_explorer", "the controls rest on the way")
    t.frames(120)
    t.screenshot("field_shuttle")
    for _ = 1, 60 * transit.LONGEST do if game.transit.way then t.frames(1) end end
    t.expect(not transit.busy(game.transit), "there")
    press(t, "B", 2)
    t.expect(chain.current().kind == "drop_ship" and chain.current().landed, "and on to the Drop Ship, on the ground")
    game.transit.way = nil
    game.view = "drone"
    t.frames(20)
    t.screenshot("field_drop_ship")
    press(t, "B", 3)
    t.expect(not transit.busy(game.transit), "in the drone's view nothing to wait for")
    game.view = "helmet"
    local giant
    for _, p in ipairs(universe.planets(v.sys)) do if not universe.landable(v.sys, p) then giant = giant or p end end
    t.expect(giant, "a planet without ground among the nine")
    chain.state().at = 2 -- (the Jump Ship's bridge)
    sim.send("survey", { place = giant })
    t.frames(6)
    t.expect(universe.state().place == giant and game.transit.cruise, "cruising there")
    t.screenshot("field_cruise")
    game.transit.cruise = nil
    sim.send("teleport", { id = chain.down() })
    t.frames(4)
    game.transit.way = nil
    t.expect(chain.current().kind == "space_station" and chain.current().world == giant, "its station")
    game.view = "drone"
    t.frames(150) -- (the giant streams in, the exposure settles)
    t.screenshot("field_giant_station")
    game.view = "helmet"
    game.story_start = nil
  end,
}

-- M19: Harbour's carving in the concourse's front wall, sealed; once the search is over it opens onto the Makers'
-- bridge, where the sibling sits in the seat under eight rings of light; the choice at the seat.
local function press(t, key, frames)
  t.key(key, true); t.frames(1)
  t.key(key, false); t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local interior = require("interior")
    local story = require("story")
    local search = require("story.search")
    local ending = require("story.ending")
    local dialogue = require("dialogue")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    game.new_game({ sibling = "mira" })
    t.frames(3)
    require("teleport").harbour() -- (up the chain: the field_start scenario)
    t.frames(2)
    game.transit.cruise = nil
    local s = chain.state()
    local hall
    for _, r in ipairs(interior.layout("harbour").rooms) do if r.name == interior.BRIDGE.name then hall = r end end
    s.walk.x, s.walk.z = hall.door.x - 4, hall.door.z - 11
    game.helmet.yaw, game.helmet.pitch = math.atan(4, 11), 0.22
    t.frames(14)
    t.screenshot("ending_carving")
    s.walk.x, s.walk.z = hall.door.x, hall.door.z - 0.5
    t.frames(2)
    t.expect(chain.use_hint():find("SEALED", 1, true), "sealed before the search is over")
    story.progress(search.id).step = #search.steps + 1
    press(t, "F", 3)
    t.expect(chain.door_open("harbour")(interior.BRIDGE.name), "the carving opens")
    s.walk.x, s.walk.z = hall.door.x, hall.z0 + 2
    game.helmet.yaw, game.helmet.pitch = 0, 0.12
    t.frames(16)
    t.screenshot("ending_bridge")
    local throne
    for _, f in ipairs(interior.layout("harbour").fixtures) do if f[1] == "throne" then throne = f end end
    s.walk.x, s.walk.z = throne[2], throne[3]
    game.helmet.pitch = 0.18
    press(t, "F", 4)
    t.expect(dialogue.open() and dialogue.open().node == "meet", "the sibling speaks")
    t.screenshot("ending_choice")
    press(t, "2", 4)
    t.expect(ending.chosen() == "wake", "Harbour woken together")
    press(t, "1", 3)
    t.expect(not dialogue.open(), "the epilogue closed")
    game.story_start = nil
  end,
}

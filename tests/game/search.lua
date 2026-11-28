-- The main thread: the sibling's Walker standing still on a world, their empty Exosuit kneeling by it, and the last
-- log, opened when the Commander walks up to the suit.
return scenario {
  seed = 1,
  timeout_s = 200,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local story = require("story")
    local search = require("story.search")
    local sensors = require("sensors")
    local dialogue = require("dialogue")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    story.state().sibling = "mira" -- (the sandbox's range, with a sibling to look for: the search at their Walker)
    local pr = story.progress(search.id)
    pr.step, pr.world, pr.walker = 7, sensors.state().world, { 260, 160 } -- (the Walker found: the suit next)
    sensors.place("sibling_walker", 260, 160, 72)
    local sx = 260 + search.SUIT
    chain.move_suit(sx - 70, chain.ground(sx - 70, 150), 150)
    game.helmet.yaw, game.helmet.pitch = math.atan(60, 10), 0.18
    t.frames(40)
    t.screenshot("search_walker")
    chain.move_suit(sx - 2, chain.ground(sx - 2, 161), 161)
    game.helmet.yaw, game.helmet.pitch = math.pi / 2, -0.35
    t.frames(story.CHECK + 5)
    t.expect(dialogue.open() and dialogue.open().tree == "log", "the last log opens at the suit")
    t.screenshot("search_log")
    t.key("1", true) t.frames(1) t.key("1", false) t.frames(2)
    t.expect(not dialogue.open() and search.objective():find("HOME", 1, true), "closed; the journal says: home")
    story.state().sibling = nil
  end,
}

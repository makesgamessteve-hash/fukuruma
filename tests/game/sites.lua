-- landing-sites spec: from the Jump Ship's bridge, the system map (M, Tab) surveys another world (Enter), whose sites
-- are offered with the station's scan of each (dangers, faint signatures, natives, the ruin); one is chosen (2). The world below the bridge is the new one.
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
    local universe = require("universe")
    local dialogue = require("dialogue")
    t.frames(3)
    game.new_game({ sibling = "castor" })
    t.frames(3)
    require("teleport").harbour() -- (up the chain: the field_start scenario)
    t.frames(2)
    game.transit.cruise = nil
    local seat, deck = interior.find("jump_ship", "seat")
    chain.state().walk = { doll = 1, docked = "jump_ship", x = seat[2], z = seat[3], deck = deck } -- (at the docked ship's seat)
    press(t, "F", 6)
    t.expect(chain.current().kind == "jump_ship", "launched")
    game.transit.cruise = nil
    local u = universe.state()
    local home = u.place
    press(t, "M", 2)
    press(t, "Tab", 2)
    local sys, target = universe.view().sys, nil
    for i in ipairs(sys.bodies) do if i ~= home and universe.landable(sys, i) and not target then target = i end end
    for _ = 1, (target - 1) do press(t, "Right", 2) end
    t.frames(4)
    t.screenshot("sites_map")
    press(t, "Return", 4)
    t.expect(game.transit.cruise, "the Jump Ship cruises there")
    game.transit.cruise = nil
    t.expect(u.place == target and dialogue.open() and dialogue.open().tree == "sites", "surveyed: its sites offered")
    local text = dialogue.text()
    t.expect(text:find("STATION'S SURVEY", 1, true) and text:find("SITE 1: ", 1, true) and text:find("FAINT", 1, true)
      and text:find("RUIN", 1, true), "the station's scan of each site: " .. text)
    t.frames(4)
    t.screenshot("sites_menu")
    if #universe.sites() >= 2 then
      press(t, "2", 4)
      t.expect(u.site == 2, "the second site")
    else
      press(t, tostring(#universe.sites() + 1), 4)
    end
    t.expect(not dialogue.open(), "the menu closed")
    game.helmet.yaw, game.helmet.pitch = 0, -0.35
    t.frames(30)
    t.screenshot("sites_below")
    game.story_start = nil
  end,
}

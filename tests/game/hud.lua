-- hud-and-help spec: the visor's panels at Harbour (credits, place, food and rest, the minimap with the way to the
-- board, the keys that work now), with a contract taken, I hiding them; the help screen on F1, its pages, Escape.
local sim = require("fk.sim")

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
    local title = require("title")
    local panels = require("panels")
    local help = require("help")
    t.frames(3)
    game.new_game({ sibling = "castor" })
    title.open(false, 1)
    t.frames(4)
    press(t, "1", 2)
    press(t, "1", 2)
    press(t, "1", 12)
    t.expect(not title.active, "in the game")
    require("teleport").harbour() -- (up the chain: the field_start scenario)
    t.frames(2)
    game.transit.cruise = nil
    game.helmet.yaw, game.helmet.pitch = 0, 0
    t.frames(10)
    local st = panels.status()
    t.expect(st.place == "CONCOURSE" and st.credits >= 0, "the status: " .. st.place)
    t.expect(panels.map(0).way, "the minimap shows the way to the board")
    local keys = {}
    for _, k in ipairs(panels.hints()) do keys[k[2]] = k[1] end
    t.expect(keys.MOVE == "WASD" and keys.HELP == "F1" and keys.MAP == "M", "the keys on the visor")
    t.screenshot("hud_harbour")
    local s = chain.state()
    for _, f in ipairs(interior.layout("harbour").fixtures) do
      if f[1] == "board" then s.walk.x, s.walk.z = f[2], f[3] end
    end
    t.frames(2)
    press(t, "F", 3)
    press(t, "1", 3)
    t.expect(require("contracts").active(), "a contract taken")
    t.expect(panels.contract()[2]:find("CR", 1, true), "the contract panel: " .. panels.contract()[2])
    t.frames(6)
    t.screenshot("hud_contract")
    press(t, "I", 2)
    t.expect(not panels.shown, "I hides the panels")
    press(t, "I", 2)
    t.expect(panels.shown, "and shows them")
    press(t, "F1", 3)
    t.expect(help.open and help.page == 1, "F1 opens the help")
    local tick = sim.tick
    t.screenshot("help_goal")
    press(t, "Right", 2)
    press(t, "Right", 2)
    t.expect(help.page == 3 and help.text(3):find("hold SHIFT", 1, true), "page 3 names the keys as bound")
    t.screenshot("help_on_foot")
    press(t, "Left", 2)
    t.expect(help.page == 2, "back a page")
    press(t, "Escape", 2)
    t.expect(not help.open and not require("menu").open, "Escape closes the help, not opening the menu")
    t.expect(sim.tick > tick, "the game ran on underneath")
  end,
}

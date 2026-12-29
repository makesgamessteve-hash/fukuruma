-- progression spec (credit sinks): the Harbour yard's desk in the concourse, its menu (a repair, the drive's next
-- step, the next licence), and a licence bought: the board then offers a farther tier.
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
    local yard = require("yard")
    local contracts = require("contracts")
    t.frames(3)
    game.new_game({ sibling = "castor" })
    t.frames(3)
    require("teleport").harbour() -- (up the chain: the field_start scenario)
    t.frames(2)
    game.transit.cruise = nil
    local desk
    for _, f in ipairs(interior.layout("harbour").fixtures) do if f[1] == "yard" then desk = f end end
    local w = chain.state().walk
    w.x, w.z = desk[2] - 4, desk[3] -- (a few steps off, looking at the desk)
    game.helmet.yaw, game.helmet.pitch = math.pi / 2, -0.1
    t.frames(14)
    t.screenshot("yard_desk")
    w.x = desk[2]
    t.frames(2)
    t.expect(chain.use_hint() == "THE HARBOUR YARD", "the desk: " .. tostring(chain.use_hint()))
    require("economy").state().credits = 900
    chain.state().dolls[1].damaged = { walker = 0.4 } -- (a Walker brought back damaged, in a hold)
    press(t, "F", 3)
    t.expect(require("dialogue").open() and #require("dialogue").options() == 4, "a repair, the drive, a licence; leave")
    t.screenshot("yard_menu")
    press(t, "3", 3) -- the tier 2 licence
    t.expect(yard.licence() == 2, "the licence for tier 2 is held")
    local farther = false
    for _, o in ipairs(contracts.offers()) do farther = farther or o.tier == 2 end
    t.expect(farther, "the board now offers a tier 2 contract")
  end,
}

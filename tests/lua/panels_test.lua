-- panels.lua and help.lua (hud-and-help spec): the visor's panels, the key line and the F1 help pages.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local contracts = require("contracts")
local panels = require("panels")
local help = require("help")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
  help.open = false
end

local function with_keys(held, fn)
  local real = fk.input
  fk.input = setmetatable({ key = function(k) return held[k] == true end, device = function() return "keyboard" end },
    { __index = real })
  local ok, err = pcall(fn)
  fk.input = real
  assert(ok, err)
end

return {
  ["keys show as they are bound, an axis's positive key with +"] = function()
    start()
    assert(panels.key("help") == "F1" and panels.key("map") == "M")
    assert(panels.key("move_y") == "W" and panels.key("move_y+") == "S")
    assert(panels.key("sprint") == "SHIFT", "LEFT is dropped")
    assert(panels.key("no_such_action") == "?")
  end,
  ["status, hints and the minimap outside draw without a contract"] = function()
    start()
    local st = panels.status()
    assert(st.credits >= 0 and #st.place > 0 and st.hunger and st.fatigue)
    assert(panels.contract() == nil or #panels.contract() == 2)
    local hints = panels.hints()
    assert(hints[#hints][1] == "F1", "help always last")
    local m = panels.map(0.5)
    assert(m.scale > 0 and m.rooms and m.dots)
    with_keys({}, function() panels.draw(320, 180, 0.5) end)
    panels.shown = false
    panels.draw(320, 180, 0.5)
    panels.shown = true
  end,
  ["a contract shows its pay"] = function()
    start()
    if not contracts.active() then contracts.take(1) end
    local con = assert(panels.contract())
    assert(con[2]:find("CR"), con[2])
    with_keys({}, function() panels.draw(320, 180, 0) end)
    local real = fk.input
    fk.input = setmetatable({ device = function() return "touch" end }, { __index = real })
    panels.draw(320, 180, 0)
    fk.input = real
  end,
  ["help pages turn with F1 and the arrows; Escape closes"] = function()
    start()
    assert(help.toggle() and help.page == 1)
    assert(help.text(3):find("SHIFT"), "keys filled in")
    assert(not help.text(5):find("{"), "no placeholder left")
    with_keys({}, function() assert(help.update(true, false)) end)
    assert(help.page == 2)
    with_keys({ Right = true }, function() help.update(false, false) end)
    assert(help.page == 3)
    with_keys({ Right = true }, function() help.update(false, false) end)
    assert(help.page == 3, "held: one page")
    with_keys({ Left = true }, function() help.update(false, false) end)
    assert(help.page == 2)
    help.draw(320, 180, "take a contract")
    help.draw(320, 180, nil)
    with_keys({}, function() help.update(false, true) end)
    assert(not help.open and not help.update(true, false), "closed: takes no keys")
    help.toggle()
    help.page = help.PAGES
    with_keys({}, function() help.update(true, false) end)
    assert(not help.open, "F1 on the last page closes")
    help.draw(320, 180)
  end,
}

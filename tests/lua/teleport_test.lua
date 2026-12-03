-- The teleport menu, for testing (F2): every doll here, its decks and its places; each place puts the Commander on
-- foot where they can stand, and "Controls" at the doll's seat.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local dialogue = require("dialogue")
local teleport = require("teleport")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function choose(i)
  sim.send("choose", { option = i })
  sim.step(game)
end

-- Picks the option whose label starts with text, paging on with "More" until it is there.
local function pick(text)
  for _ = 1, 20 do
    local more
    for i, o in ipairs(dialogue.options()) do
      if o[1]:sub(1, #text) == text then return choose(i) end
      if o[1] == "More" then more = i end
    end
    assert(more, "no option " .. text .. " in " .. tostring(dialogue.text()))
    choose(more)
  end
end

return {
  ["F2 opens the menu; a place on a deck puts the Commander there on foot"] = function()
    start()
    sim.send("teleport_menu", {})
    sim.step(game)
    assert(dialogue.open() and dialogue.open().tree == "teleport")
    pick("Jump Ship")
    assert(dialogue.open().node == "decks")
    pick("the Crown")
    assert(dialogue.open().node == "places")
    pick("Seat")
    local w = chain.walking()
    assert(not dialogue.open() and w and w.deck == require("dolls.jump_ship_interior").CROWN, "on the Crown")
    assert(chain.find(w.doll).kind == "jump_ship" and chain.use_hint(), "at the seat: " .. tostring(chain.use_hint()))
    sim.send("teleport_menu", {})
    sim.step(game)
    pick("Exploration Walker")
    pick("Controls")
    assert(not chain.walking() and chain.current().kind == "walker", "at the Walker's controls")
    sim.send("teleport_menu", {})
    sim.step(game)
    pick("Exosuit")
    assert(chain.on_foot() and not chain.walking(), "out on foot")
    sim.send("teleport_menu", {})
    sim.step(game)
    pick("Close")
    assert(not dialogue.open())
  end,
  ["every place on every deck of every doll is somewhere to stand"] = function()
    start()
    local n = 0
    for _, d in ipairs(chain.state().dolls) do
      if d.kind ~= "exosuit" then
        local decks = teleport.decks(d.kind)
        assert(decks[1] == 1, d.kind)
        for _, deck in ipairs(decks) do
          local l = interior.deck(d.kind, deck)
          for _, p in ipairs(teleport.places(d.kind, deck)) do
            assert(interior.free(l, p[2], p[3], function() return true end), d.kind .. " deck " .. deck .. ": " .. p[1])
            n = n + 1
          end
        end
      end
    end
    assert(n > 200, "places: " .. n)
    assert(#teleport.decks("jump_ship") >= 44, "the Jump Ship's lifts reach its platforms")
  end,
  ["pages: more goes round, back goes up"] = function()
    start()
    dialogue.menu("teleport", "decks", { doll = chain.state().dolls[1].id })
    local opts = dialogue.options()
    assert(#opts == teleport.PAGE + 2 and #opts <= 9 and opts[teleport.PAGE + 1][1] == "More" and opts[#opts][1] == "Back")
    for _ = 1, 10 do choose(teleport.PAGE + 1) end
    assert(dialogue.open().node == "decks")
    choose(#dialogue.options())
    assert(dialogue.open().node == "dolls")
  end,
}

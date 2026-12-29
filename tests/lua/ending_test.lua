-- story/ending.lua (M19): the carving sealed until the search is over; the bridge, the seat and the three choices.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local interior = require("interior")
local story = require("story")
local search = require("story.search")
local ending = require("story.ending")
local dialogue = require("dialogue")
local universe = require("universe")
local contracts = require("contracts")

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

local function fixture(name)
  for _, f in ipairs(interior.layout("harbour").fixtures) do if f[1] == name then return f end end
end

return {
  ["the carving: sealed, then open; the seat; each choice and what it leaves"] = function()
    local ok, err = pcall(function()
      for _, choice in ipairs({ { 1, "take" }, { 2, "wake" }, { 3, "free" } }) do
        game.new_game({ sibling = "mira" })
        sim.step(game)
        require("teleport").harbour()
        local s = chain.state()
        local hall
        for _, r in ipairs(interior.layout("harbour").rooms) do if r.name == interior.BRIDGE.name then hall = r end end
        s.walk.x, s.walk.z = hall.door.x, hall.door.z - 0.5
        assert(chain.use_hint():find("SEALED", 1, true), "sealed: " .. tostring(chain.use_hint()))
        sim.send("use")
        sim.step(game)
        assert(not chain.door_open("harbour")(interior.BRIDGE.name), "it does not open")
        assert(ending.seated() and not ending.ready())
        story.progress(search.id).step = #search.steps + 1 -- (the search over)
        assert(ending.ready() and chain.use_hint():find("OPEN", 1, true))
        sim.send("use")
        sim.step(game)
        assert(chain.door_open("harbour")(interior.BRIDGE.name), "the carving opens")
        local reach, pay = universe.reach(), contracts.offers()[1].pay
        local throne = fixture("throne")
        s.walk.x, s.walk.z = throne[2], throne[3]
        assert(interior.free(interior.layout("harbour"), throne[2], throne[3], chain.door_open("harbour")), "the seat's place is free")
        assert(chain.use_hint():find("MIRA", 1, true), tostring(chain.use_hint()))
        sim.send("use")
        sim.step(game)
        assert(dialogue.open() and dialogue.open().node == "meet" and #dialogue.options() == 4)
        sim.send("choose", { option = choice[1] })
        sim.step(game)
        assert(ending.chosen() == choice[2] and dialogue.open().node == choice[2], "chosen: " .. choice[2])
        assert(dialogue.text():find("MIRA", 1, true) or dialogue.text():find("Mira", 1, true))
        sim.send("choose", { option = 1 })
        sim.step(game)
        assert(not dialogue.open() and search.objective():find("GOES ON", 1, true), "the epilogue closed; free play")
        if choice[2] == "wake" then assert(universe.reach() == reach * 2 and ending.seated()) end
        if choice[2] == "free" then
          contracts.state().offers = nil
          assert(contracts.offers()[1].pay > pay and not ending.seated())
        end
        if choice[2] == "take" then assert(not ending.seated() and chain.use_hint():find("SEAT", 1, true)) end
        sim.send("use")
        sim.step(game)
        assert(dialogue.open() and dialogue.open().node == "after", "the seat again: how things stand")
        dialogue.state().open = nil
        assert(ending.draw(nil, nil, 0, 0) == 0)
        assert(ending.draw(fk.gfx.model("models/exosuit.glb"), function() return { 0, 0, 0 } end, 0, 3, nil) == 1, "the sibling drawn")
      end
    end)
    dialogue.state().open = nil
    sandbox()
    assert(ok, err)
    assert(not ending.ready() and ending.chosen() == nil and universe.reach() == universe.RANGE * (universe.range_factor and universe.range_factor() or 1))
  end,
}

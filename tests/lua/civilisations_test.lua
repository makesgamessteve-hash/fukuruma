-- factions.lua, settlements.lua, dialogue.lua, artifacts.lua and thieves.lua (M11 specs).
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local sensors = require("sensors")
local factions = require("factions")
local settlements = require("settlements")
local dialogue = require("dialogue")
local artifacts = require("artifacts")
local thieves = require("thieves")
local interior = require("interior")
local survival = require("survival")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function step(n)
  for _ = 1, n or 1 do sim.step(game) end
end

local function find(kind)
  for _, d in ipairs(chain.state().dolls) do
    if d.kind == kind then return d end
  end
end

local function natives()
  local out = {}
  for _, h in ipairs(sensors.hazards()) do
    if h.kind == "native" then out[#out + 1] = h end
  end
  return out
end

return {
  ["factions from the seed; reputation moves the attitude"] = function()
    start()
    local key = sensors.state().world
    local a, b = factions.of(key), factions.of(key)
    assert(a.natives.name == b.natives.name and a.spacefarers.id:find("#spacefarers", 1, true))
    local f = a.thieves
    assert(factions.attitude(f) == factions.ATTITUDES[f.base] and factions.reputation(f) == 0)
    factions.change(f, 200)
    assert(factions.reputation(f) == 100 and factions.attitude(f) == "trading")
    factions.change(f, -400)
    assert(factions.reputation(f) == -100 and factions.attitude(f) == "hostile")
  end,
  ["settlements and their natives; hostile natives throw spears"] = function()
    start()
    assert(settlements.habitable() and #natives() == settlements.PER_WORLD * settlements.NATIVES)
    local places = settlements.of(sensors.state().world)
    assert(#places == settlements.PER_WORLD and #places[1].buildings >= 5)
    local n = natives()[1]
    local x = n.x
    step(settlements.THINK * 20)
    assert(n.x ~= x or n.stride > 0, "they walk about")
    assert(settlements.draw({}, { places[1].x, 0, places[1].z }) >= 1)
    factions.change(settlements.faction(), -200)
    chain.move_suit(n.x + 2, chain.ground(n.x + 2, n.z), n.z)
    local before = survival.state().integrity
    step(settlements.THINK * 3)
    assert(survival.state().integrity < before, "a spear")
  end,
  ["huts and towers are solid: the suit walks round them"] = function()
    start()
    local places = settlements.of(sensors.state().world)
    local count = 0
    for _, s in ipairs(places) do count = count + #s.buildings end
    assert(#chain.state().buildings.ids == count, "a body for each building")
    local s, b = places[1], places[1].buildings[1]
    local hx, hz = s.x + b.x, s.z + b.z
    chain.move_suit(hx - b.size, chain.ground(hx - b.size, hz), hz) -- in front of it, walking into it
    sim.send("move", { x = 3, z = 0, fx = 1, fz = 0 })
    step(120)
    sim.send("move", { x = 0, z = 0, fx = 1, fz = 0 })
    assert(chain.suit().x < hx - b.size * 0.4, "stopped at the wall: " .. (chain.suit().x - hx))
  end,
  ["a talk: options by attitude, effects, the end"] = function()
    start()
    local n = natives()[1]
    chain.move_suit(n.x + 2, chain.ground(n.x + 2, n.z), n.z)
    step(2)
    assert(chain.use_hint():find("TALK TO", 1, true))
    sim.send("use", {})
    step()
    assert(dialogue.open() and dialogue.text():find(settlements.faction().name, 1, true))
    assert(#dialogue.options() == 4, "ruins, thieves, trade, goodbye")
    sim.send("choose", { option = 9 })
    step()
    assert(dialogue.open(), "no such option: nothing happens")
    sim.send("choose", { option = 2 }) -- the thieves
    step()
    assert(sensors.state().contacts["told-hideout"], "the hideout is told")
    sim.send("choose", { option = 1 })
    step()
    assert(not dialogue.open())
    dialogue.state().open = { tree = "natives", node = "peace" }
    factions.change(settlements.faction(), -200)
    assert(#dialogue.options() == 1, "the ruin is not told to the hostile")
    for _, name in ipairs({ "respect", "gift", "insult" }) do dialogue.EFFECTS[name](settlements.faction()) end
    assert(dialogue.draw(480, 270))
    dialogue.state().open = nil
    assert(not dialogue.draw(480, 270) and dialogue.text() == nil and #dialogue.options() == 0)
  end,
  ["the ruin: glyphs, a wrong pylon, the guardian, the right order"] = function()
    start()
    local key = sensors.state().world
    local site = artifacts.of(key)
    table.sort({ table.unpack(site.order) })
    for i = 1, 3 do assert(site.order[artifacts.glyphs(site, i)] == i) end
    artifacts.wake(site.order[3], site, key)
    local pr = artifacts.progress(key)
    assert(pr.guard > sim.tick and pr.step == 0)
    chain.move_suit(site.x, chain.ground(site.x, site.z), site.z)
    local before = survival.state().integrity
    step(math.floor(artifacts.GUARD.every / sim.dt) + 1)
    assert(survival.state().integrity < before, "the guardian's pulse")
    for _, i in ipairs(site.order) do artifacts.wake(i, site, key) end
    assert(pr.solved)
    artifacts.wake(1, site, key)
    assert(pr.solved, "solved stays solved")
    step(survival.CHECK)
    assert(survival.state().found.artifacts[key], "into the codex's finds")
    assert(artifacts.draw({}, { site.x, 0, site.z }, 0) == 1 and artifacts.draw({}, { 1e6, 0, 1e6 }, 0) == 0)
  end,
  ["boarders search every open room on the way; shut rooms are passed by"] = function()
    start()
    local ship = find("jump_ship")
    local path = thieves.path("jump_ship")
    local rooms, cargo = 0, false
    for _, wp in ipairs(path) do
      if wp.ransack then rooms = rooms + 1 end
      if wp.wait then cargo = wp.door == "cargo deck" end
    end
    assert(rooms >= 5 and cargo, "the rooms before the cargo deck, then the cargo deck: " .. rooms)
    local deck = interior.layout("jump_ship").boarding_deck -- (the Jump Ship's hold: Frame 1's top deck)
    chain.state().at = ship.id
    ship.stores = 12
    local s = chain.state()
    s.doors = s.doors or {}
    s.doors["jump_ship#" .. deck .. "/quarters 1"] = true -- (one room shut)
    local p = thieves.board(ship)
    local searched = {}
    sim.listen("ransacked", function(e) searched[e.room] = true end)
    step(math.floor(900 / sim.dt))
    assert(searched.galley and ship.stores <= 8, "the galley searched, its stores taken")
    assert(not searched["quarters 1"] and searched["quarters 2"], "the shut room passed by")
    assert((ship.looted or 0) >= 1 and p.step > #p.path, "and the cargo deck looted (a raid of its own may have come too)")
  end,
  ["rival spacefarers fly in, hail and act on their attitude"] = function()
    start()
    local rivals = require("rivals")
    local key = sensors.state().world
    local heard = {}
    for _, e in ipairs({ "rival", "hail", "rival_gift" }) do sim.listen(e, function(d) heard[e] = d end) end
    local f = factions.of(key).spacefarers
    factions.change(f, 200) -- (friendly)
    rivals.state().at = sim.tick
    step(2)
    local ship = rivals.ship()
    assert(ship and heard.rival and ship.mode == "approach", "a ship comes in")
    step(math.floor((rivals.FROM / rivals.SPEED + 5) / sim.dt))
    assert(heard.hail and heard.rival_gift and sensors.state().contacts["told-ruin"], "it hailed and shared the ruin")
    step(math.floor((rivals.STAY + 70) / sim.dt))
    assert(not rivals.ship() and rivals.state().at > sim.tick, "it left; the next visit later")
    factions.change(f, -400) -- (hostile)
    rivals.state().at = sim.tick
    step(math.floor((rivals.FROM / rivals.SPEED + 5) / sim.dt))
    local taken = false
    for _, d in ipairs(chain.state().dolls) do taken = taken or d.stolen ~= nil end
    assert(heard.hail.attitude == "hostile" and taken, "a hostile crew takes a doll left alone")
    assert(rivals.draw({}, { 0, 0, 0 }) == 1)
  end,
  ["the tyrant: rumours, the stronghold, and a talk that decides it"] = function()
    start()
    local story = require("story")
    local key = sensors.state().world
    local places = settlements.of(key)
    chain.move_suit(places[1].x + 10, chain.ground(places[1].x + 10, places[1].z), places[1].z)
    step(story.CHECK + 1)
    local pr = story.progress("the_tyrant")
    assert(pr.step == 2 and sensors.state().contacts["told-stronghold"], "the rumour, the stronghold on the sensors")
    local tyrant
    for _, h in ipairs(sensors.hazards()) do if h.kind == "tyrant" then tyrant = h end end
    chain.move_suit(tyrant.x + 2, chain.ground(tyrant.x + 2, tyrant.z), tyrant.z)
    step()
    assert(chain.use_hint() == "TALK TO THE TYRANT")
    sim.send("use", {})
    step()
    assert(dialogue.open() and dialogue.open().tree == "tyrant")
    local options = dialogue.options()
    sim.send("choose", { option = #options - 1 }) -- stand against the tyrant, without the shield: the spears
    local before = survival.state().integrity
    step()
    assert(survival.state().integrity < before and not pr.outcome and not dialogue.open(), "the guards' spears")
    sim.send("shield", {})
    step()
    sim.send("use", {})
    step()
    options = dialogue.options()
    sim.send("choose", { option = #options - 1 })
    step(story.CHECK + 1)
    assert(pr.outcome == "challenged" and tyrant.deposed and pr.step == 3, "behind the shield, the tyrant backs down")
    assert(settlements.draw({}, { tyrant.x, 0, tyrant.z }) >= 1)
  end,
  ["raids: only on dolls left alone, a minute on the sensors first, turned away by coming back; sealed: boarded"] = function()
    start()
    local le, walker, rate = find("land_explorer"), find("walker"), thieves.RATE
    local s, e = thieves.state(), require("economy").state()
    assert(not thieves.unattended(find("jump_ship")) and not thieves.unattended(chain.current()), "only dolls on the ground")
    chain.state().at, chain.state().walk = find("exosuit").id, nil -- (on foot, a kilometre off)
    chain.move_suit(le.x + 1000, chain.ground(le.x + 1000, le.z), le.z)
    step() -- (the Exosuit follows the suit)
    walker.x, walker.z = le.x + 990, le.z -- (the Walker beside the Commander: attended)
    assert(thieves.unattended(le) and not thieves.unattended(walker))
    local ok, err = pcall(function()
      thieves.RATE = { 0, 0, 0, 0, 0 }
      step(thieves.CHECK * 2)
      assert(not s.raid and s.alone["d" .. le.id] and not s.alone["d" .. walker.id], "left alone: counted, but no raid at rate 0")
      thieves.RATE = { 1e6, 1e6, 1e6, 1e6, 1e6 }
      step(thieves.CHECK)
      local r, c = s.raid, sensors.state().contacts.raiders
      assert(r and r.doll == le.id and c and c.kind == "raiders", "raiders set out, on the sensors")
      thieves.RATE = rate
      local dist = function() return math.sqrt((c.x - le.x) ^ 2 + (c.z - le.z) ^ 2) end
      assert(math.abs(dist() - thieves.APPROACH) < 50, "seen far out")
      e.samples.grazer = 10
      step(math.floor((thieves.WARNING - 5) / sim.dt))
      c = sensors.state().contacts.raiders
      assert(c and dist() < 100 and not le.stolen and #s.parties == 0, "closing, not there yet, at 55 s")
      step(math.floor(6 / sim.dt))
      assert(not s.raid and not sensors.state().contacts.raiders, "arrived")
      if le.stolen then
        local to = le.stolen.to
        local go = math.sqrt((to.x - le.x) ^ 2 + (to.z - le.z) ^ 2)
        assert(go >= thieves.DRIVE[1] - 50 and go <= thieves.DRIVE[2] + 50, "driven a few kilometres: " .. go)
        assert(e.samples.grazer >= 4 and e.samples.grazer <= 7, "a share of the stock taken: " .. e.samples.grazer)
        le.stolen = nil
      else
        assert(#s.parties == 1 and s.parties[1].doll == le.id, "or boarded")
        s.parties = {}
      end
      thieves.raid(le) -- turned away: the Commander comes back
      chain.move_suit(le.x + 20, chain.ground(le.x + 20, le.z), le.z)
      step()
      assert(not s.raid and not le.stolen, "the raiders turned away")
      chain.state().at = le.id -- sealed before leaving: boarded, never driven off, and the upkeep runs
      sim.send("seal", {})
      step()
      assert(le.sealed and chain.sealed("land_explorer"))
      chain.state().at = find("exosuit").id
      chain.move_suit(le.x + 1000, chain.ground(le.x + 1000, le.z), le.z)
    step() -- (the Exosuit follows the suit)
      local wear = le.wear
      thieves.raid(le)
      step(math.floor(thieves.WARNING / sim.dt) + 2)
      assert(#s.parties == 1 and not le.stolen, "sealed: boarded, not stolen")
      assert(le.wear - wear > thieves.WARNING * 2 / require("living").AIR, "sealing works the life support hard")
    end)
    thieves.RATE = rate
    assert(ok, err)
  end,
  ["thefts, recovery, boarding, sealing"] = function()
    start()
    local le = find("land_explorer")
    assert(not thieves.steal(find("jump_ship")), "only dolls on the ground")
    assert(thieves.steal(le) and not thieves.steal(le))
    sim.send("board", { id = le.id })
    step()
    assert(chain.current() ~= le, "a stolen doll cannot be boarded")
    step(120)
    local list = thieves.stolen_list(0, 0)
    assert(#list == 1 and list[1].doll == le)
    chain.move_suit(le.x + 5, chain.ground(le.x + 5, le.z), le.z)
    step()
    sim.send("use", {})
    step()
    assert(le.stolen == nil)
    local ship = find("jump_ship")
    chain.state().at = ship.id
    local p = thieves.board(ship)
    sim.send("seal", {})
    step()
    local deck = interior.layout("jump_ship").boarding_deck
    assert(not chain.door_open("jump_ship", deck)("cargo deck"))
    step(math.floor((thieves.PATIENCE + 120) / sim.dt)) -- (the walk to the cargo deck, then the wait)
    assert(#thieves.state().parties == 0 and not ship.looted and p.waited >= thieves.PATIENCE)
    sim.send("seal", {}) -- (again: unsealed)
    step()
    assert(not ship.sealed and chain.door_open("jump_ship", deck)("cargo deck"), "unsealed: the doors open")
    chain.state().walk = { doll = ship.id, x = 0, z = 2, deck = deck }
    thieves.board(ship)
    assert(thieves.draw({}, chain.interior_frame) == 3)
  end,
}

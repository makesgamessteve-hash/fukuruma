-- crews spec, rosters (add-crews phase 2): every doll out in the chain has a crew; the first of each kind the written
-- officers, later ones generated officers; everyone else made from the seed and the same every time; their days;
-- the officers' bonuses composed into the factors they touch; rosters saved, and made for saves from before crews.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local save = require("fk.save")
local chain = require("chain")
local crews = require("crews")
local bonus = require("bonus")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function doll(kind)
  for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
end

local function near(a, b) return math.abs(a - b) < 1e-9 end

return {
  ["the first doll of each kind has its written officers; others none"] = function()
    start()
    local counts = { walker = 1, land_explorer = 3, drop_ship = 4, continental_explorer = 6, space_station = 8, jump_ship = 12 }
    local written = 0
    for kind, n in pairs(counts) do
      local list = crews.officers(doll(kind))
      assert(#list == n, kind .. ": " .. #list)
      for _, o in ipairs(list) do
        assert(o.written and o.name and o.role and o.dept and o.text and o.look.opts, kind)
        written = written + 1
      end
      assert(crews.state().of[doll(kind).id] == kind .. "#1")
    end
    assert(written == 34, "34 written officers")
    assert(crews.officers(doll("jump_ship"))[2].name == "Rafael Inoue")
    assert(crews.roster(doll("exosuit")) == nil and #crews.officers(doll("exosuit")) == 0, "the Exosuit has no crew")
  end,
  ["a later station gets generated officers; a doll recalled and sent out has its crew back"] = function()
    start()
    local js, first = doll("jump_ship"), doll("space_station")
    local second = chain.deploy_from(js, "space_station")
    sim.step(game)
    local key = crews.state().of[second.id]
    assert(key == "space_station#2", tostring(key))
    local list = crews.officers(second)
    assert(#list == 8 and not list[1].written and list[1].archetype and list[1].name ~= "Irena Volk")
    assert(list[1].role == "Station chief", "the same roles")
    local names = list[1].name .. list[2].name
    -- recalled: its roster is free; out again: the same roster
    for i, d in ipairs(chain.state().dolls) do if d == second then table.remove(chain.state().dolls, i) break end end
    sim.step(game)
    assert(crews.state().rosters[key].doll == nil and crews.state().of[second.id] == nil)
    local again = chain.deploy_from(js, "space_station")
    sim.step(game)
    assert(crews.state().of[again.id] == key)
    list = crews.officers(again)
    assert(list[1].name .. list[2].name == names, "the same people")
    assert(crews.state().of[first.id] == "space_station#1")
    -- generated officers give half the bonus
    local wear = bonus.factor("wear", again)
    assert(near(wear, 0.875) and near(bonus.factor("wear", first), 0.75), "wear: " .. wear)
    assert(near(bonus.sum("rivals"), 15), "a written comms officer's 10 and a generated one's 5")
  end,
  ["everyone aboard is a person: the same every time, families in family cabins"] = function()
    start()
    local key = crews.state().of[doll("jump_ship").id]
    assert(crews.count("jump_ship") == 12000 + 1500 + 2500 and crews.count("walker") == 6)
    local a, b = crews.person(key, 500), crews.person(key, 500)
    for k, v in pairs(a) do if type(v) ~= "table" then assert(b[k] == v, k) end end
    assert(a.name and a.job and a.workplace and a.cabin == 500 and a.watch and a.mess >= 1 and a.mess <= 21)
    assert(crews.person(key, 501).name ~= a.name or crews.person(key, 501).job ~= a.job)
    local officer = crews.person(key, 3)
    assert(officer.name == "Oyelaran Dube" and officer.workplace == "bridge")
    -- partners: each with a crew member of their own, in that member's cabin; children with a partner's family
    local seen = {}
    for i = 12001, 13500 do
      local p = crews.person(key, i)
      assert(p.partner and p.family > 12 and p.family <= 12000 and p.cabin == p.family and not seen[p.family])
      seen[p.family] = true
    end
    local child = crews.person(key, 14000)
    assert(child.child and child.age <= 17 and seen[child.family] and child.workplace == "school")
    local station = crews.state().of[doll("space_station").id]
    assert(crews.person(station, 1500 + 200 + 1).child, "the station's families too")
    -- what play changed is laid over, and only that is kept
    crews.change(key, 500, "cabin", 77)
    assert(crews.person(key, 500).cabin == 77 and crews.state().rosters[key].changed[500].cabin == 77)
  end,
  ["their days: watches, meals, pastimes, school"] = function()
    start()
    local key = crews.state().of[doll("jump_ship").id]
    local p = crews.person(key, 600)
    local H = crews.HOUR
    local s = (p.watch - 1) * 8
    local function at(h) return crews.where(p, (s + h) * H) end
    assert(at(1).place == "work" and at(1).room == p.workplace and not at(1).moving)
    assert(at(0.1).moving, "the first quarter hour: on the way")
    assert(at(8.5).place == "mess" and at(8.5).room == "mess " .. p.mess)
    assert(at(10).place == "pastime" and (at(10).room == p.pastimes[1] or at(10).room == p.pastimes[2]))
    assert(at(10).room ~= nil and crews.where(p, (s + 34) * H).place == "pastime")
    assert(at(18).place == "cabin" and at(23.5).place == "mess")
    local o = crews.person(key, 1)
    assert(crews.where(o, ((o.watch - 1) * 8 + ((o.index - 1) % 4) * 0.5 + 12) * H).place == "work", "officers stand two watches")
    assert(crews.where(o, ((o.watch - 1) * 8 + ((o.index - 1) % 4) * 0.5 + 7.7) * H).place == "mess")
    assert(crews.where(o, ((o.watch - 1) * 8 + ((o.index - 1) % 4) * 0.5 + 18) * H).place == "pastime")
    assert(crews.where(o, ((o.watch - 1) * 8 + ((o.index - 1) % 4) * 0.5 + 22) * H).place == "cabin")
    local child, partner = crews.person(key, 14000), crews.person(key, 12500)
    assert(crews.where(child, 10 * H).place == "school" and crews.where(child, 15 * H).place == "playground")
    assert(crews.where(child, 7.5 * H).place == "mess" and crews.where(child, 22 * H).place == "cabin")
    assert(crews.where(partner, 10 * H).place == "work" and crews.where(partner, 12.5 * H).place == "mess")
    assert(crews.where(partner, 19 * H).place == "pastime" and crews.where(partner, 2 * H).place == "cabin")
  end,
  ["the officers' bonuses reach their factors"] = function()
    start()
    local js, ss, ce, le, dr = doll("jump_ship"), doll("space_station"), doll("continental_explorer"), doll("land_explorer"), doll("drop_ship")
    assert(near(bonus.factor("jump_range"), 1.1 * 1.05))
    assert(near(bonus.factor("catch", js), 1.1) and near(bonus.factor("catch", ss), 1.1) and near(bonus.factor("catch", ce), 1))
    assert(near(bonus.factor("wear", js), 0.75) and near(bonus.factor("wear", dr), 0.75))
    assert(near(bonus.factor("pay"), 1.05 * 1.05) and near(bonus.factor("prices"), 0.95))
    assert(near(bonus.factor("reputation"), 1.1 * 1.2) and bonus.sum("rivals") == 10)
    assert(near(bonus.factor("contacts", "land_explorer"), 1.5) and near(bonus.factor("contacts", "continental_explorer"), 1.5))
    assert(near(bonus.factor("sensor_range", ce), 1.15) and near(bonus.factor("mend", ce), 1.5))
    assert(near(bonus.factor("speed", le), 1.1) and near(bonus.factor("grade", doll("walker")), 1.1))
    assert(bonus.has("clone_rested") and not bonus.has("nothing") and bonus.factor("nothing") == 1)
    -- the universe: the jump range
    local universe = require("universe")
    assert(near(universe.reach(), universe.RANGE * 1.1 * 1.05), "reach " .. universe.reach())
    -- factions: rivals friendlier, gains larger
    local factions = require("factions")
    local f = factions.of(universe.key())
    assert(factions.reputation(f.spacefarers) == 10 and factions.reputation(f.natives) == 0)
    factions.change(f.natives, 10)
    assert(near(factions.reputation(f.natives), 10 * 1.1 * 1.2))
    factions.change(f.natives, -5)
    assert(near(factions.reputation(f.natives), 10 * 1.1 * 1.2 - 5), "losses are not made larger")
    -- the galley: a meal takes less of the stores
    local living = require("living")
    living.FIXTURES.eat.act(js)
    assert(near(js.stores, 12 - 0.8), "stores " .. js.stores)
    -- the clone wakes fed and rested
    local ls = living.state()
    ls.hunger, ls.fatigue = 0.9, 0.9
    require("survival").hurt(5)
    sim.step(game)
    assert(ls.hunger < 0.1 and ls.fatigue < 0.1, "fed and rested")
    -- research runs faster
    local research = require("research")
    research.state().current = { id = research.tree[1][1], left = 10 }
    research.tick()
    assert(near(research.state().current.left, 10 - sim.dt * 1.2))
    -- without crews (before install, or none out): every factor is 1
    local source = bonus.source
    bonus.source = nil
    assert(bonus.factor("wear") == 1 and bonus.sum("rivals") == 0 and not bonus.has("clone_rested"))
    bonus.source = source
  end,
  ["rosters are saved; a save from before crews gets them on load"] = function()
    start()
    local js = doll("jump_ship")
    local second = chain.deploy_from(js, "space_station")
    sim.step(game)
    local names = crews.officers(second)[1].name
    local data = save.decode(save.encode(save.snapshot()))
    start()
    save.restore(data)
    assert(crews.officers(chain.find(second.id))[1].name == names, "restored")
    -- an old save: no crews at all
    local snap = save.snapshot()
    snap.sim.components.crews = nil
    start()
    save.restore(save.decode(save.encode(snap)))
    assert(sim.get(chain.id, "crews") == nil)
    sim.step(game)
    assert(#crews.officers(doll("jump_ship")) == 12, "made on load")
  end,
}

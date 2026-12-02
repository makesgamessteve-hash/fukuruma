-- crews spec, talking and writing (add-crews phases 5 and 6): F at an officer on watch opens a talk (report, small talk
-- or the next step of their thread, carry on); a thread's last step gives the bonus at 1.5 times; F at anyone else
-- gives their name, job, a line and where to find them; generated officers speak their archetype's lines; officers
-- report events in the ship AI's place with their portraits; the journal's crew page from the codex.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local crews = require("crews")
local bonus = require("bonus")
local dialogue = require("dialogue")
local crew = require("dialogue.crew")
local interior = require("interior")
local aboard = require("people.aboard")
local jsi = require("dolls.jump_ship_interior")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function doll(kind)
  for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
end

local function choose(i)
  sim.send("choose", { option = i })
  sim.step(game)
end

-- The Commander on the Crown beside officer k's station.
local function at_station(k)
  local js = doll("jump_ship")
  sim.tick = math.floor((11 * 3600 - crews.START) / sim.dt) -- (11:00: the chief engineer on watch)
  require("thieves").state().raid_at = sim.tick + 1e7
  local layout = interior.deck("jump_ship", jsi.CROWN)
  local st = crews.stations("jump_ship")[k]
  chain.state().at = js.id
  chain.state().walk = { doll = js.id, deck = jsi.CROWN, x = layout.seat[1] + st[1] * 0.85, z = layout.seat[2] + st[2] * 0.85 }
  return js
end

return {
  ["the chief engineer reports the Jump Ship's wear; how are you: small talk, then the thread"] = function()
    start()
    local js = at_station(8)
    assert(crews.officers(js)[8].role == "Chief engineer")
    assert(chain.use_hint() == "TALK TO NGOZI ADEYEMI", tostring(chain.use_hint()))
    sim.send("use", {})
    sim.step(game)
    local o = dialogue.open()
    assert(o and o.tree == "crew" and o.node == "start" and o.officer == 8)
    assert(dialogue.text():find("CHIEF ENGINEER Ngozi Adeyemi: 'Commander. Hear that creak?", 1, true), dialogue.text())
    js.wear = 0.25
    choose(1)
    assert(dialogue.text():find("ADEYEMI: 'Engineering: engines at 75 %.'", 1, true), dialogue.text())
    choose(1) -- how are you: no thread step yet, small talk
    assert(crews.officers(js)[8].thread == 0 and dialogue.text():find("ADEYEMI: '", 1, true))
    choose(2)
    assert(not dialogue.open(), "carry on")
    local factor = bonus.factor("wear", js)
    for step = 1, 3 do
      require("contracts").state().done = crews.THREAD[step]
      sim.send("use", {})
      sim.step(game)
      choose(2)
      assert(crews.officers(js)[8].thread == step, "thread step " .. step)
      assert(dialogue.text():find(require("crews.jump_ship")[8].thread[step], 1, true))
      choose(2)
    end
    assert(math.abs(bonus.factor("wear", js) - (1 + (factor - 1) * 1.5)) < 1e-9, "the payoff: the bonus at 1.5 times")
    sim.send("use", {})
    sim.step(game)
    choose(2)
    assert(crews.officers(js)[8].thread == 3, "a thread ends")
  end,
  ["an officer off watch is not at their station; nobody near, no talk"] = function()
    start()
    local js = doll("jump_ship")
    local off
    for k, w in ipairs(aboard.on_watch(js, 11 * 3600 + sim.dt)) do if not w then off = k end end -- (at_station sets 11:00)
    at_station(off)
    assert(chain.use_hint() ~= "TALK TO " .. crews.officers(js)[off].name:upper())
    chain.state().walk.x = chain.state().walk.x + 100
    assert(crew.officer_near(js, interior.deck("jump_ship", jsi.CROWN), 1e5, 1e5) == nil)
    assert(crew.officer_near(doll("exosuit") or js, { rooms = {} }, 0, 0) == nil, "no bridge, no officers")
  end,
  ["anyone else: their name, their job, a line and where to find them; only where their day puts them"] = function()
    start()
    local st = doll("space_station")
    local key = crews.state().of[st.id]
    local i, p
    for k = 9, 200 do
      p = crews.person(key, k)
      local at = aboard.target("space_station", p, crews.where(p, crews.clock()))
      if at and at[1] == 2 then i = k break end
    end
    chain.state().at, chain.state().walk = st.id, { doll = st.id, deck = 2, x = 0, z = 3 }
    crew.pointed = { doll = st.id, person = i, name = p.name }
    assert(chain.use_hint() == "TALK TO " .. p.name:upper())
    crew.pointed = nil
    local o1 = crews.person(key, 1)
    local at1 = aboard.target("space_station", o1, crews.where(o1, crews.clock()))
    sim.send("use", { person = 1 }) -- (an officer met off watch: their own talk)
    sim.step(game)
    assert((dialogue.open() ~= nil) == (at1 ~= nil and at1[1] == 2))
    if dialogue.open() then assert(dialogue.open().officer == 1) dialogue.state().open = nil end
    sim.send("use", { person = i })
    sim.step(game)
    assert(dialogue.open() and dialogue.open().node == "person")
    local text = dialogue.text()
    assert(text:find(p.name .. ", " .. p.job:upper() .. ": '", 1, true) and text:find(" on deck ", 1, true), text)
    choose(1)
    assert(not dialogue.open())
    chain.state().walk.deck = 3
    sim.send("use", { person = i })
    sim.step(game)
    assert(not dialogue.open(), "not on this deck")
    assert(not crew.here(st, 0, 2) and not crew.here(st, 1.5, 2) and not crew.here(st, 10 ^ 6, 2))
  end,
  ["generated officers speak their archetype's lines, their name filled in"] = function()
    start()
    local second = chain.deploy_from(doll("jump_ship"), "space_station")
    sim.step(game)
    for _, o in ipairs(crews.officers(second)) do
      local lines = crew.lines(o, second)
      assert(lines.greet and #lines.small == 3 and #lines.thread == 3)
      assert(not table.concat(lines.thread, " "):find("{", 1, true), "filled in")
      assert(crew.report(o, second):find("%d"), crew.report(o, second))
    end
    for name, a in pairs(crews.archetypes) do
      assert(#a.report == 3 and #a.small >= 3 and #a.thread == 3 and a.greet, name)
      for _, r in ipairs(a.report) do assert(r:find("%s", 1, true), name .. ": a report has its numbers") end
    end
    for kind, list in pairs(crews.written) do
      for _, o in ipairs(list) do
        assert(o.greet and o.report:find("%s", 1, true) and #o.small == 3 and #o.thread == 3, kind .. ": " .. o.name)
      end
    end
    for key, f in pairs(crew.REPORTS) do assert(type(f(second)) == "string", key) end
  end,
  ["officers report events in the ship AI's place, with their portraits"] = function()
    start()
    local ds = doll("drop_ship")
    chain.state().at, chain.state().walk = ds.id, nil
    local o, d = require("ship_ai").reporter("autopilot")
    assert(o.name == "Noor Vasquez-Lind" and d == ds, "the Drop Ship's pilot")
    assert(require("ship_ai").reporter("researched") == nil, "the ship AI's own")
    game.ai = game.ai or {}
    sim.emit("autopilot", { position = { 0, 0, 0 }, kind = "drop_ship", id = ds.id, strength = 0.5 })
    sim.step(game)
    assert(game.ai.who and game.ai.who.role == "Pilot")
    assert(require("ship_ai").draw(game.ai, 0, 480, 270), "drawn with the portrait")
  end,
  ["the journal's crew page: each doll's officers, their bonuses and threads, with portraits"] = function()
    start()
    dialogue.menu("crew_page", "dolls", { page = 0 })
    local opts = dialogue.options()
    assert(#opts == 5 and opts[4][1] == "More", "three dolls a page")
    local js
    for _ = 1, 3 do
      for k, opt in ipairs(dialogue.options()) do if opt[1] == "Jump Ship" then js = k end end
      if js then break end
      choose(4)
      assert(dialogue.open().page > 0)
    end
    local page = dialogue.open().page
    choose(js)
    assert(dialogue.open().node == "doll" and dialogue.text():find("THREAD 0/3", 1, true), dialogue.text())
    assert(crew.draw_portraits({}, 480, 270) == 4)
    choose(1)
    assert(dialogue.open().at == 4 and dialogue.text():find("ADEYEMI", 1, true))
    choose(2)
    choose(2)
    choose(2)
    assert(dialogue.open().node == "dolls" and dialogue.open().page == page)
    dialogue.state().open = nil
    assert(crew.draw_portraits({}, 480, 270) == 0)
  end,
}

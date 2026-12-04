-- crews spec, life aboard (add-crews phase 4): everyone where their day puts them at the ship's hour. The Drop Ship's
-- mess at the evening meal; a Space Station's bar at night; a school morning on the Jump Ship; the station's corridor at
-- a change of watch, people on their way; boarders aboard the Land Explorer: its lounge empty, the crew in their cabins.
-- Talking (phases 5 and 6): the Jump Ship's chief engineer at her station, her greeting and report; a crew member in
-- the mess; the journal's crew page; the Drop Ship's pilot reporting the autopilot with her portrait.
local sim = require("fk.sim")

local function press(t, key, frames)
  t.key(key, true); t.frames(1)
  t.key(key, false); t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game, chain, crews, interior = require("game"), require("chain"), require("crews"), require("interior")
    local aboard = require("people.aboard")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    local function doll(kind)
      for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
    end
    local thieves = require("thieves")
    local function at_hour(h) -- shortcut: the clock set, and no raid begun in the hours skipped
      sim.tick = math.floor((h * 3600 - crews.START) / sim.dt)
      thieves.state().parties, thieves.state().raid_at = {}, sim.tick + 1e7
    end
    -- Walks into the first room of a type on a doll at hour h, looking in from its door; returns how many are drawn.
    local function visit(kind, type, h, shot)
      local d = doll(kind)
      if h then at_hour(h) end
      local at = aboard.places(kind)[type][1]
      local layout = interior.deck(kind, at[1])
      local room
      for _, r in ipairs(layout.rooms) do if r.name == at[2] then room = r end end
      chain.state().at = d.id
      chain.state().walk = { doll = d.id, x = room.door.x + room.side * 0.6, z = room.door.z, deck = at[1] > 1 and at[1] or nil }
      game.helmet.yaw, game.helmet.pitch = room.side * math.pi / 2, -0.12
      t.frames(40) -- (the index of who is where, then the figures, a few a frame)
      local met = aboard.people(game.officer_view, d, layout, room.door.x, room.door.z)
      t.expect(#met <= aboard.BUDGET, type .. ": within the budget")
      if shot then t.screenshot(shot) end
      return #met, room
    end
    local n = visit("drop_ship", "mess", 16.5, "aboard_mess_dinner")
    t.expect(n >= 6, "the mess at dinner: " .. n)
    n = visit("space_station", "bar", 19.5, "aboard_bar_night")
    t.expect(n >= 4, "the bar at night: " .. n)
    n = visit("jump_ship", "school", 10.5, "aboard_school_morning")
    t.expect(n >= 6, "a school morning: " .. n)
    -- the station's corridor at the change of watch: people on their way
    local st = doll("space_station")
    at_hour(8.05)
    chain.state().at, chain.state().walk = st.id, { doll = st.id, x = 0, z = 3, deck = 2 }
    game.helmet.yaw, game.helmet.pitch = 0, -0.05
    t.frames(40)
    local walking = 0
    for _, s in ipairs(aboard.people(game.officer_view, st, interior.deck("space_station", 2), 0, 3)) do
      if s[5] == "walk" then walking = walking + 1 end
    end
    t.expect(walking > 0, "on their way along the corridor: " .. walking)
    t.screenshot("aboard_watch_change")
    -- boarders aboard the Land Explorer: the lounge empties, the crew shut in their cabins
    local le = doll("land_explorer")
    at_hour(19.5)
    thieves.board(le)
    visit("land_explorer", "lounge", nil, "aboard_boarders")
    local idx = game.officer_view.index[crews.state().of[le.id]]
    local at = aboard.places("land_explorer").lounge[1]
    t.expect(idx.ready and not idx.rooms[at[1] .. "/" .. at[2]] and next(idx.moving) == nil, "the lounge empty, nobody about")
    thieves.state().parties = {}
    -- talking: the chief engineer at her station on the Crown
    local dialogue, jsi = require("dialogue"), require("dolls.jump_ship_interior")
    local js = doll("jump_ship")
    at_hour(11)
    local crown = interior.deck("jump_ship", jsi.CROWN)
    local st8 = crews.stations("jump_ship")[8]
    chain.state().at = js.id
    chain.state().walk = { doll = js.id, deck = jsi.CROWN, x = crown.seat[1] + st8[1] * 0.85, z = crown.seat[2] + st8[2] * 0.85 }
    game.helmet.yaw, game.helmet.pitch = math.atan(st8[1], st8[2]), -0.2
    t.frames(30)
    t.expect(chain.use_hint() == "TALK TO NGOZI ADEYEMI", "at her station: " .. tostring(chain.use_hint()))
    press(t, "F", 3)
    t.expect(dialogue.open() and dialogue.open().officer == 8, "a talk with the chief engineer")
    t.screenshot("aboard_talk_officer")
    press(t, "1", 3)
    t.expect(dialogue.text():find("upkeep at", 1, true), "her report: " .. tostring(dialogue.text()))
    t.screenshot("aboard_talk_report")
    press(t, "2", 3)
    t.expect(not dialogue.open(), "carry on")
    -- her thread's last step: a choice (crews spec)
    crews.roster(js).officers[8].thread = 2
    require("contracts").state().done = crews.THREAD[3]
    press(t, "F", 3)
    press(t, "2", 3)
    t.expect(dialogue.options()[2] and dialogue.options()[2][1] == "Send it to Harbour.", "the closing choice: " .. tostring(dialogue.text()))
    t.screenshot("aboard_talk_choice")
    press(t, "2", 3)
    t.expect(crews.officers(js)[8].choice == 2 and crews.officers(js)[8].thread == 3, "chosen: research faster")
    press(t, "2", 3)
    t.expect(not dialogue.open(), "carry on")
    -- a crew member in the Drop Ship's mess at dinner: F at the nearest
    visit("drop_ship", "mess", 16.5)
    local crew = require("dialogue.crew")
    local ds = doll("drop_ship")
    local at = aboard.places("drop_ship").mess[1]
    local mess = interior.deck("drop_ship", at[1])
    for _, r in ipairs(mess.rooms) do
      if r.name == at[2] then
        local w = chain.walking()
        local seat = aboard.people(game.officer_view, ds, mess, w.x, w.z)
        for _, s in ipairs(seat) do if s[5] == "sit" then w.x, w.z = s[2] - r.side * 0.9, s[3] break end end
        game.helmet.yaw, game.helmet.pitch = r.side * math.pi / 2, -0.35
      end
    end
    t.frames(5)
    t.expect(crew.pointed ~= nil, "someone within reach")
    press(t, "F", 3)
    t.expect(dialogue.open() ~= nil, "a talk with " .. tostring(crew.pointed and crew.pointed.name))
    t.screenshot("aboard_talk_person")
    dialogue.state().open = nil
    -- the journal's crew page, from the codex
    press(t, "X", 2)
    local options = dialogue.options()
    press(t, tostring(#options - 1), 2) -- (the crews)
    press(t, "1", 3)
    t.expect(dialogue.open() and dialogue.open().node == "doll", "a doll's officers")
    t.screenshot("aboard_crew_page")
    dialogue.state().open = nil
    -- the Drop Ship's pilot reports the autopilot, with her portrait
    chain.state().at, chain.state().walk = ds.id, nil
    t.frames(2)
    sim.emit("autopilot", { position = { ds.x, ds.y, ds.z }, kind = "drop_ship", id = ds.id, strength = 0.5 })
    t.frames(4)
    t.expect(game.ai.who and game.ai.who.name == "Noor Vasquez-Lind", "the pilot reports it")
    t.screenshot("aboard_officer_report")
    print("aboard state hash " .. sim.hash())
  end,
}

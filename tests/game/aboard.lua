-- crews spec, life aboard (add-crews phase 4): everyone where their day puts them at the ship's hour. The Drop Ship's
-- mess at the evening meal; a Space Station's bar at night; a school morning on the Jump Ship; the station's corridor at
-- a change of watch, people on their way; boarders aboard the Land Explorer: its lounge empty, the crew in their cabins.
local sim = require("fk.sim")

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
      t.expect(#met <= aboard.BUDGET, shot .. ": within the budget")
      t.screenshot(shot)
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
    print("aboard state hash " .. sim.hash())
  end,
}

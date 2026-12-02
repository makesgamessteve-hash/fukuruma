-- vessel-interiors spec (decks and lifts): aboard the Continental Explorer, its lift lobby by the bridge; F takes the
-- lift down a deck, where a corridor of themed rooms streams in; a door shut there stays shut on that deck only; and
-- the lift goes back up to the main deck.
local sim = require("fk.sim")

local function press(t, key, frames)
  t.key(key, true); t.frames(1)
  t.key(key, false); t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 180,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local interior = require("interior")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 }) -- (the High level's lamps and shadows)
    t.frames(5)
    local ce
    for _, d in ipairs(chain.state().dolls) do
      if d.kind == "continental_explorer" then ce = d end
    end
    chain.state().at, chain.state().walk = ce.id, { doll = ce.id, x = 0, z = 1 } -- shortcut: aboard, on its main deck
    local w = chain.walking()
    local function lift(dir)
      for _, f in ipairs(chain.walk_layout(w).fixtures) do
        if f[1] == "lift" and f.dir == dir then return f end
      end
    end
    local down = lift(1)
    w.x, w.z = down[2] - (down[2] > 0 and 1.2 or -1.2), down[3]
    game.helmet.yaw, game.helmet.pitch = (down[2] > 0 and 1 or -1) * math.pi / 2, -0.05
    t.frames(12)
    t.expect(chain.use_hint():find("LIFT DOWN TO DECK 2", 1, true), "at the lift: " .. tostring(chain.use_hint()))
    t.screenshot("decks_lift")
    press(t, "F", 2)
    w = chain.walking()
    t.expect(w.deck == 2, "down on deck 2")
    game.helmet.yaw, game.helmet.pitch = 0, -0.05 -- down the deck's corridor
    w.x, w.z = 0, 2
    t.frames(20)
    t.screenshot("decks_corridor")
    local room
    for _, r in ipairs(chain.walk_layout(w).rooms) do
      if r.door and r.type ~= "lift" and not room then room = r end
    end
    w.x, w.z = room.door.x + room.side * 1.6, room.door.z
    game.helmet.yaw, game.helmet.pitch = room.side * math.pi / 2, -0.1
    t.frames(12)
    t.screenshot("decks_room")
    w.x, w.z = room.door.x - room.side * 1.0, room.door.z -- (out of the doorway: a door does not shut on anyone)
    t.frames(1)
    press(t, "F", 2)
    t.expect(not chain.door_open("continental_explorer", 2)(room.name), "shut on deck 2")
    t.expect(chain.door_open("continental_explorer")(room.name), "the main deck's door of that name is open")
    local up = lift(-1)
    w.x, w.z = up[2] - (up[2] > 0 and 1.2 or -1.2), up[3]
    t.frames(1)
    t.expect(chain.use_hint() == "LIFT UP TO THE MAIN DECK", "the way up: " .. tostring(chain.use_hint()))
    press(t, "F", 2)
    t.expect(chain.walking().deck == nil, "back on the main deck")
    -- the bridges, made by hand: seen from the seat, looking back across them
    for _, kind in ipairs({ "continental_explorer", "jump_ship" }) do
      local d
      for _, o in ipairs(chain.state().dolls) do if o.kind == kind then d = o end end
      local deck = interior.layout(kind).seat_deck -- (the Jump Ship's: the Crown, a deck of its own)
      local seat = interior.deck(kind, deck).seat
      chain.state().at, chain.state().walk = d.id, { doll = d.id, x = seat[1], z = seat[2] - 1.5, deck = deck }
      game.helmet.yaw, game.helmet.pitch = math.pi, -0.12
      t.frames(12)
      t.screenshot("decks_bridge_" .. kind)
    end
    -- the Continental Explorer's seat, consoles and instruments from where a person stands behind them (fix-jump-ship-scale:
    -- a person's size, the panel within a seated arm's reach)
    local d
    for _, o in ipairs(chain.state().dolls) do if o.kind == "continental_explorer" then d = o end end
    local seat = interior.layout("continental_explorer").seat
    chain.state().at, chain.state().walk = d.id, { doll = d.id, x = seat[1] + 1.0, z = seat[2] - 2.2 }
    game.helmet.yaw, game.helmet.pitch = -0.25, -0.35
    t.frames(12)
    t.screenshot("decks_seat_person")
    print("decks state hash " .. sim.hash())
  end,
}

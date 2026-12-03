-- jump-ship-interior spec (add-keel-line): the Jump Ship's interior where the hangars scenario does not go. Riding
-- the keel car between frames with the folded stations passing over the glass; an end lounge at a frame ring; a
-- collar's lamp, amber once its station is out; the Crown looking ahead, and aft from its balcony; the Drop Ship's
-- hangar and its ramp; the Crown's express lift at the Bow; the Bow's crew deck; the teleport menu (testing); the
-- ship from the survey drone, its racks full.
local sim = require("fk.sim")

local function press(t, key, frames)
  t.key(key, true); t.frames(1)
  t.key(key, false); t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 300,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local interior = require("interior")
    local jsi = require("dolls.jump_ship_interior")
    t.frames(5)
    local ship
    for _, d in ipairs(chain.state().dolls) do if d.kind == "jump_ship" then ship = d end end
    local s = chain.state()
    s.at = ship.id
    local function find(name, test)
      for _, f in ipairs(chain.walk_layout().fixtures) do
        if f[1] == name and (not test or test(f)) then return f end
      end
    end
    local function at(deck, x, z, yaw, pitch)
      s.walk = { doll = ship.id, deck = deck, x = x, z = z }
      game.helmet.yaw, game.helmet.pitch = yaw, pitch
      t.frames(10)
    end
    -- the keel car, out of the Bow towards Frame 5: a minute in, at speed under the racks
    local bow = jsi.STOPS[7]
    at(nil, 0, bow.z + 1, math.pi, 0.25)
    t.expect(chain.use_hint() == "TAKE THE TRAM", "the keel line: " .. tostring(chain.use_hint()))
    press(t, "F", 1)
    press(t, "1", 1) -- (where to: Frame 5)
    for _ = 1, 60 * 60 do sim.step(game) end
    t.frames(6)
    local ride = s.walk.ride
    t.expect(ride and ride.v > 200 and ride.v <= jsi.KEEL_LINE.top, "riding at speed: " .. tostring(ride and ride.v))
    t.expect(chain.ride_readout(s.walk):find("KM TO FRAME 5", 1, true), "the readout: " .. tostring(chain.ride_readout(s.walk)))
    t.screenshot("keel_ride")
    s.walk.ride = nil
    -- Frame 3's concourse: its columns and fountains in its colour, the sign over the way out to the keel line
    at(nil, 10, jsi.STOPS[4].z + 5, -0.1, 0.08)
    t.screenshot("keel_concourse")
    -- an end lounge at Frame 4's ring, looking back down the ship
    local f4 = jsi.STOPS[5].z
    at(nil, jsi.GALLERY.reach + 60, f4, -math.pi / 2, 0.1)
    t.expect(chain.walk_layout().rooms and find("tram", function(f) return f.stop == "end lounge" and f[2] > 0 end), "at the end lounge")
    t.screenshot("keel_lounge")
    -- a collar: its lamp green while the station is aboard, amber once it is out
    local lift = find("lift", function(f) return f.to and f.to > 24 and f[2] > 0 and f[3] > f4 end)
    at(nil, lift[2] - 1.2, lift[3] - 1, math.pi * 0.75, -0.1)
    local held = ship.hold.space_station
    ship.hold.space_station = lift.to - 24 - 1
    t.frames(4)
    t.expect(chain.use_hint():find("PLATFORM", 1, true), "the clamp lift: " .. tostring(chain.use_hint()))
    t.screenshot("keel_collar_out")
    ship.hold.space_station = held
    -- the Crown, looking ahead over its controls and the officers' horseshoe
    at(jsi.CROWN, 0, jsi.CROWN_AT.z - 16, 0, -0.12)
    t.expect(chain.walk_layout().name == "the Crown", "in the Crown")
    t.screenshot("keel_crown_ahead")
    -- the observation balcony, looking aft down the length of the ship
    at(jsi.CROWN, 0, jsi.CROWN_AT.z - jsi.CROWN_AT.r - 11.5, math.pi, -0.6)
    t.screenshot("keel_crown_balcony")
    -- the Drop Ship in its hangar, and the Bow's crew deck
    at(jsi.HANGAR, 0, 0.44 * 220000 + 40, 0, 0.15)
    t.expect(find("ramp", function(f) return f.kind == "drop_ship" end), "the Drop Ship's ramp")
    t.screenshot("keel_hangar")
    local ramp = find("ramp", function(f) return f.kind == "drop_ship" end) -- (its ramp drawn, up to the Drop Ship)
    at(jsi.HANGAR, ramp[2] + 2, ramp[3] - 10, 0, 0.05)
    t.screenshot("keel_hangar_ramp")
    -- the Crown's express lift at the Bow: its car by the front wall, the way out through the wall to its shaft
    local bow_lift = (function() at(nil, 0, bow.z, 0, 0) return find("lift", function(f) return f.to == jsi.CROWN end) end)()
    at(nil, bow_lift[2] - 3, bow_lift[3] - 10, 0.25, 0.05)
    t.screenshot("keel_express_lift")
    at(jsi.district(7, 1), 0, 3, 0, 0)
    t.expect(chain.walk_layout().theme == "crew" and find("clone"), "the crew deck, its clone bay")
    t.screenshot("keel_crew_deck")
    -- the teleport menu (testing, F2): the dolls, then the Jump Ship's decks
    press(t, "F2", 2)
    press(t, "1", 2)
    t.expect(require("dialogue").open() and require("dialogue").open().node == "decks", "the Jump Ship's decks")
    t.screenshot("keel_teleport_menu")
    require("dialogue").state().open = nil
    -- seated at the controls, the survey drone off the beam: the twenty folded stations in their racks
    s.walk = nil
    game.view = "drone"
    game.drone.yaw, game.drone.pitch = math.pi * 0.8, 0.3
    t.frames(10)
    t.screenshot("keel_drone_racks")
    game.view = "helmet"
    print("keel_line state hash " .. sim.hash())
  end,
}

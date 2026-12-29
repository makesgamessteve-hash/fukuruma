-- vessel-interiors and jump-ship-interior specs (hangar boarding, interior transit): up from the Jump Ship's seat in
-- the Crown, its lift down to the Bow; the keel line aft to Frame 3; the gallery's tram out to a station's collar; the
-- clamp lift up to the platform under the folded station; up its boarding lift, to its bridge, and out of its cradle at its
-- controls.
local sim = require("fk.sim")

local function press(t, key, frames)
  t.key(key, true); t.frames(1)
  t.key(key, false); t.frames(frames or 1)
end

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local interior = require("interior")
    local jsi = require("dolls.jump_ship_interior")
    t.frames(5)
    local ship
    for _, d in ipairs(chain.state().dolls) do
      if d.kind == "jump_ship" then ship = d end
    end
    chain.state().at = ship.id
    t.frames(2)
    press(t, "F", 2)
    local w = chain.walking()
    t.expect(w and w.deck == jsi.CROWN, "up from the seat, in the Crown")
    local function find(name, test) -- a fixture on the deck the Commander is on
      for _, f in ipairs(chain.walk_layout(w).fixtures) do
        if f[1] == name and (not test or test(f)) then return f end
      end
    end
    local function stand(f) w.x, w.z = f[2], f[3] + 1 t.frames(2) end
    local function carried() -- a ride or a lift, run without drawing until it stops
      for _ = 1, 60 * 600 do
        local now = chain.walking()
        if not (now.ride or now.lift) then break end
        sim.step(game)
      end
      t.frames(2)
      w = chain.walking()
    end
    game.helmet.yaw, game.helmet.pitch = math.pi, -0.05 -- aft, along the whole ship
    t.frames(12)
    t.screenshot("hangars_crown")
    local tram = require("tram")
    local function points() return (tram.waypoint(chain.walk_layout(w), w, "jump_ship", { name = "x" }) or {})[3] end
    t.expect(points() == "SEAT", "the visor: back to the seat, with a contract to fly")
    stand(find("lift"))
    t.expect(chain.use_hint() == "LIFT TO THE KEEL DECK", "the Crown's lift: " .. tostring(chain.use_hint()))
    press(t, "F", 2)
    t.expect(chain.walking().lift, "in the lift")
    game.helmet.yaw, game.helmet.pitch = math.pi, -0.2
    for _ = 1, 60 * 20 do sim.step(game) end -- (twenty seconds down the tower)
    t.frames(6)
    t.screenshot("hangars_lift")
    carried()
    t.expect(w.deck == nil, "down at the Bow")
    local function ride(to) -- the use command at a stop, where to (more than two stops), and the ride undrawn
      press(t, "F", 1)
      for _ = 1, 3 do -- (paging on with "More stops" until it is offered)
        local key, more
        for i, o in ipairs(require("dialogue").options()) do
          if o[1] == to then key = i elseif o[1] == "More stops" then more = i end
        end
        t.expect(key or more, "the tram offers " .. to)
        press(t, tostring(key or more), 1)
        if key then break end
      end
      t.expect(chain.walking().ride, "riding")
      carried()
    end
    stand(find("tram", function(f) return f.line == "keel" and f.stop == "Bow" end))
    game.helmet.yaw, game.helmet.pitch = math.pi, 0.05
    t.frames(10)
    t.screenshot("hangars_bow")
    t.expect(chain.use_hint() == "TAKE THE TRAM", "the keel line: " .. tostring(chain.use_hint()))
    ride("Frame 3")
    t.expect(math.abs(w.z - jsi.STOPS[4].z) < 5, "at Frame 3")
    t.expect(points() == "KEEL LINE", "the visor: the keel line, back to the Bow")
    stand(find("tram", function(f) return f.line == "Frame 3 starboard" and f.stop == "Frame 3 concourse" end))
    t.expect(chain.use_hint() == "TAKE THE TRAM", "the gallery's tram: " .. tostring(chain.use_hint()))
    ride("Station collar")
    t.expect(points() == "TRAM", "the visor out at the collar: the gallery's tram")
    game.helmet.yaw, game.helmet.pitch = 0, 0.6 -- the folded stations over the gallery's glass
    t.frames(10)
    t.screenshot("hangars_gallery")
    stand(find("lift", function(f) return f.to and f.to > 24 and f[3] > jsi.STOPS[4].z end))
    t.expect(chain.use_hint():find("PLATFORM", 1, true), "the clamp lift: " .. tostring(chain.use_hint()))
    press(t, "F", 2)
    carried()
    local ramp = find("ramp")
    t.expect(w.deck and w.deck > 24 and ramp, "on the station's platform")
    game.helmet.yaw, game.helmet.pitch = 0, 1.0
    t.frames(10)
    t.screenshot("hangars_platform")
    stand(ramp)
    w.z = ramp[3]
    t.frames(2)
    t.expect(chain.use_hint() == "BOARD THE SPACE STATION", "its boarding lift: " .. tostring(chain.use_hint()))
    press(t, "F", 2)
    carried()
    w = chain.walking()
    t.expect(w.docked == "space_station", "inside the folded station")
    local seat
    for _, f in ipairs(interior.layout("space_station").fixtures) do if f[1] == "seat" then seat = f end end
    w.x, w.z = seat[2], seat[3]
    game.helmet.yaw, game.helmet.pitch = 0, 0
    t.frames(3)
    t.screenshot("hangars_station_bridge")
    t.expect(chain.use_hint() == "LAUNCH THE SPACE STATION")
    local held = ship.hold.space_station
    press(t, "F", 3)
    t.expect(chain.current().kind == "space_station" and not chain.walking() and ship.hold.space_station == held - 1,
      "out of its cradle at the station's controls")
    print("hangars state hash " .. sim.hash())
  end,
}

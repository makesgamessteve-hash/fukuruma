-- story-start spec: the title screen; a new game (a sister, a clone bay); Harbour's concourse with its crews and
-- mission board; the tram to the Jump Ship's berth, its boarding lift up, to its seat; the launch; and docking at Harbour again,
-- the same ship.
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
    local title = require("title")
    local story = require("story")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 }) -- (the High level's lamps and shadows)
    t.frames(3)
    game.new_game({ sibling = "castor" }) -- (what a player's game shows behind its title: the field)
    title.open(false, 1)
    t.frames(12)
    local tick = sim.tick
    t.frames(3)
    t.expect(sim.tick == tick, "the world waits behind the title")
    t.screenshot("story_title")
    press(t, "1", 2) -- a new game
    t.expect(title.step == "sibling", "asked whom the Commander is looking for")
    press(t, "1", 2) -- a sister
    press(t, "1", 12) -- a clone wakes
    t.expect(not title.active and game.in_story() and story.state().sibling == "mira", "a new game, looking for Mira")
    require("teleport").harbour() -- (up the chain: the field_start scenario)
    t.frames(2)
    game.transit.cruise = nil
    local s = chain.state()
    local harbour = s.dolls[1]
    t.expect(harbour.kind == "harbour" and harbour.hold.jump_ship == 1 and s.walk and not s.walk.docked, "on foot at Harbour")
    game.helmet.yaw, game.helmet.pitch = 0, 0
    t.frames(14)
    t.screenshot("story_concourse")
    local function fixture(kind, name, at)
      local n = 0
      for _, f in ipairs(interior.layout(kind).fixtures) do
        if f[1] == name then
          n = n + 1
          if n == (at or 1) then return f end
        end
      end
    end
    local function stand(f, dx, dz)
      s.walk.x, s.walk.z = f[2] + (dx or 0), f[3] + (dz or 0)
      t.frames(2)
    end
    stand(fixture("harbour", "board")) -- the mission board: a contract
    t.expect(chain.use_hint():find("MISSION BOARD", 1, true), "the board: " .. tostring(chain.use_hint()))
    press(t, "F", 3)
    t.screenshot("story_board")
    t.expect(require("dialogue").options()[1][1]:find("(tier 1, calm)", 1, true), "each offer shows its tier and risk")
    press(t, "1", 3)
    local contracts = require("contracts")
    t.expect(contracts.active() and contracts.active().tutorial, "the first contract is taken")
    t.expect(contracts.objective():find("TRAM", 1, true), "the journal points to the tram")
    local tram = require("tram") -- the visor's pointer leads there, and a car waits at the stop
    t.expect(tram.waypoint(interior.layout("harbour"), s.walk, "harbour", contracts.active())[3] == "TRAM", "the pointer: the tram")
    stand(fixture("harbour", "tram"), 0, 8)
    game.helmet.yaw, game.helmet.pitch = math.pi, -0.05
    t.frames(8)
    t.screenshot("story_tram_waits")
    game.helmet.yaw, game.helmet.pitch = 0, 0
    stand(fixture("harbour", "tram")) -- the corridor's tram stop
    t.expect(chain.use_hint():find("TRAM", 1, true), "the tram: " .. tostring(chain.use_hint()))
    press(t, "F", 2)
    for _ = 1, 900 do
      if not s.walk.ride then break end
      t.frames(1)
    end
    t.expect(not s.walk.ride and s.walk.z < -10000, "the tram came to the Jump Ship's berth, far down the hangar")
    game.helmet.yaw, game.helmet.pitch = math.pi, 0.75 -- (the Jump Ship's bow hangs overhead)
    t.frames(10)
    t.screenshot("story_berth")
    stand(fixture("harbour", "ramp"), 1.5, 9) -- (the boarding lift's shaft, up to the ship)
    game.helmet.yaw, game.helmet.pitch = math.pi, 0.35
    t.frames(10)
    t.screenshot("story_ramp")
    game.helmet.pitch = 0
    stand(fixture("harbour", "ramp"))
    t.expect(chain.use_hint():find("BOARD THE JUMP SHIP", 1, true), "the boarding lift: " .. tostring(chain.use_hint()))
    press(t, "F", 3)
    t.expect(s.walk.lift and not s.walk.docked, "on the lift, not aboard yet")
    for _ = 1, 60 * 3 do sim.step(game) end
    game.helmet.yaw, game.helmet.pitch = math.pi / 2, 0.1
    t.frames(6)
    t.screenshot("story_boarding_lift")
    for _ = 1, 60 * 30 do if s.walk.lift then sim.step(game) end end
    t.expect(s.walk.docked == "jump_ship" and not s.walk.lift, "aboard the docked Jump Ship")
    s.walk.x, s.walk.z = 0, require("dolls.jump_ship_interior").STOPS[4].z -- (a frame's concourse: the folded stations overhead)
    game.helmet.yaw, game.helmet.pitch = 0, 0.6
    t.frames(10)
    t.screenshot("story_docked_racks")
    local jsi = require("dolls.jump_ship_interior")
    for _, f in ipairs(interior.layout("jump_ship").fixtures) do -- (aboard at the Bow: the lift up to the Crown)
      if f[1] == "lift" and f.to == jsi.CROWN then stand(f, 0, 1) end
    end
    t.expect(chain.use_hint() == "LIFT TO THE CROWN", "the Crown's lift: " .. tostring(chain.use_hint()))
    press(t, "F", 3)
    for _ = 1, 60 * 300 do -- (the lift up the bow tower, without drawing it)
      if not s.walk.lift then break end
      sim.step(game)
    end
    t.frames(2)
    t.expect(s.walk.deck == jsi.CROWN, "up in the Crown")
    stand((interior.find("jump_ship", "seat"))) -- (the fixture only: its deck is the one the Commander is on)
    t.expect(chain.use_hint():find("LAUNCH", 1, true), "the seat: " .. tostring(chain.use_hint()))
    press(t, "F", 6)
    t.expect(game.transit.cruise, "out of the berth behind a dark screen")
    game.transit.cruise = nil
    local ship = chain.current()
    t.expect(ship.kind == "jump_ship" and not s.walk and harbour.hold.jump_ship == 0, "launched, at its controls")
    t.expect(require("contracts").objective():find("GALAXY MAP", 1, true), "the journal: the map and the jump")
    game.helmet.yaw, game.helmet.pitch = 0, 0
    t.frames(10)
    t.screenshot("story_launched")
    local id = ship.id
    press(t, "B", 8) -- up to Harbour: the ship docks
    game.transit.cruise = nil
    t.expect(chain.current() == harbour and s.walk and s.walk.docked == "jump_ship" and harbour.hold.jump_ship == 1, "docked, on foot at its seat")
    t.expect(game.ai.text and game.ai.text:find("HARBOUR", 1, true), "the ship AI says so: " .. tostring(game.ai.text))
    press(t, "F", 6)
    t.expect(chain.current().id == id and chain.current() == ship, "and launched again: the same ship")
    game.story_start = nil
  end,
}

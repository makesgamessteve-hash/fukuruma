-- dolls/cockpit.lua (cockpits spec): the cabins around the seats, their screens, and how far the head turns.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local cockpit = require("dolls.cockpit")
local chain = require("chain")
local mat4 = require("mat4")

return {
  ["every doll but the Exosuit has a cabin with its screens"] = function()
    for _, d in ipairs(dolls.list) do
      if d.id == "exosuit" or d.id == "harbour" then assert(cockpit.build({}, d) == nil, "steered on foot; no bridge to find")
      else
        local parts, lights = cockpit.parts(d.cockpit)
        local bridge = require("dolls.bridges")[d.id]
        if bridge then -- the big dolls' bridges, made by hand, add their own stations and lights
          local more, more_lights = cockpit.parts(d.cockpit, d.id)
          assert(#more > #parts and #more_lights > #lights, d.id .. ": its bridge")
        end
        assert(#parts > 10, d.id)
        local built = cockpit.build({}, d)
        assert(built.shell and built.panel and built.glow and #built.spots == d.cockpit.screens, d.id)
      end
    end
  end,
  ["every cockpit is full of controls, each its own, all on their surfaces"] = function()
    local seen = {}
    for _, id in ipairs({ "walker", "land_explorer", "continental_explorer", "drop_ship", "space_station", "jump_ship" }) do
      local c = dolls.by_id[id].cockpit
      local kinds, controls, shows = {}, 0, 0
      for _, spec in ipairs(c.instruments) do
        kinds[spec[1]] = (kinds[spec[1]] or 0) + 1
        seen[spec[1]] = true
      end
      for _, k in ipairs({ "buttons", "switches", "knobs", "keyboard", "breakers" }) do controls = controls + (kinds[k] or 0) end
      for _, k in ipairs({ "gauge", "bars", "radar", "horizon", "annunciator", "lamps", "monitor" }) do shows = shows + (kinds[k] or 0) end
      local moving = 0
      for _, mv in ipairs(cockpit.layout(c).moving) do moving = moving + 1 end
      assert(controls >= 8 and shows >= 7 and moving >= 4, id .. ": " .. controls .. " controls, " .. shows .. " displays, " .. moving .. " moving")
      local f, a = cockpit.footprints(c)
      for x, p in ipairs(f) do
        local s = a[p[3]]
        local hw, hh = s.w / 2 / s.k, s.h / 2 / s.k
        if p[3] ~= "shield" and p[3] ~= "floor" then
          assert(p[4] >= -hw and p[5] <= hw and p[6] >= -hh and p[7] <= hh, id .. ": " .. p[2] .. " #" .. p[1] .. " on its " .. p[3])
        end
        for y = x + 1, #f do
          local q = f[y]
          assert(not (q[3] == p[3] and p[4] < q[5] - 0.005 and q[4] < p[5] - 0.005 and p[6] < q[7] - 0.005 and q[6] < p[7] - 0.005),
            id .. ": " .. p[2] .. " #" .. p[1] .. " and " .. q[2] .. " #" .. q[1] .. " overlap")
        end
      end
    end
    for k, v in pairs(require("dolls.instruments")) do
      if type(v) == "function" then assert(seen[k], "the kit's " .. k .. " is used somewhere") end
    end
    -- the signature pieces (cockpits spec: each doll its own cockpit)
    local function has(id, kind, bind)
      for _, s in ipairs(dolls.by_id[id].cockpit.instruments) do if s[1] == kind and (not bind or s.bind == bind) then return true end end
    end
    assert(has("walker", "stick", "track_left") and has("walker", "lamps", "steep"), "the Walker: twin sticks, the slope lamp")
    assert(has("land_explorer", "telegraph") and has("continental_explorer", "yoke") and has("continental_explorer", "hud"))
    assert(has("drop_ship", "stick", "lift") and has("space_station", "jump_lever") and has("jump_ship", "lamps", "hold:space_station"))
  end,
  ["a cockpit without a list gets the default; mistakes name the instrument"] = function()
    local c = { width = 8, height = 5, depth = 7, posts = 2, screens = 2 }
    assert(#cockpit.layout(c).moving >= 2, "the default cockpit")
    c.instruments = { { "gauge" }, { "throttle_wheel", on = "panel" } }
    local ok, err = pcall(cockpit.layout, c)
    assert(not ok and err:find("instrument 4", 1, true) and err:find("throttle_wheel", 1, true), err)
    c.instruments = { { "gauge", on = "ceiling" } }
    ok, err = pcall(cockpit.layout, c)
    assert(not ok and err:find("unknown surface 'ceiling'", 1, true), err)
    c.instruments = { { "COLORS" } }
    assert(not pcall(cockpit.layout, c), "the kit's colours are not an instrument")
    c.instruments = { { "gauge", mirror = true, at = { 0.4, -0.2 } } }
    assert(#cockpit.layout(c).moving == 2 and #cockpit.footprints(c) == 4, "mirrored: two of it")
  end,
  ["the controls follow the steering and show the doll's state"] = function()
    local r = cockpit.readout(nil, 5)
    assert(r.throttle == 0 and r.time == 5 and r.charge == 1, "at rest")
    local walker = { kind = "walker", x = 0, y = 0, z = 0, yaw = math.pi, speed = 9, drive = { throttle = 1, turn = 0.5, lift = 0 }, hold = { exosuit = 1 }, steep = true }
    r = cockpit.readout(walker)
    assert(r.throttle == 1 and r.speed == 1 and math.abs(r.heading - 0.5) < 1e-9 and r.steep and not r.auto and r["hold:exosuit"] == 1)
    assert(r.track_left == 0.5 and r.track_right == 1, "the left side slows to turn left")
    walker.auto, walker.drive = { target = 1 }, nil
    r = cockpit.readout(walker)
    assert(r.auto and r.throttle == 1, "the autopilot: the levers follow its speed")
    local ce = { kind = "continental_explorer", x = 0, y = 1e9, z = 0, speed = 0, drive = { throttle = 0, turn = 0, lift = -1 }, hold = {} }
    r = cockpit.readout(ce)
    assert(r.altitude == 1 and r.climb == -1, "sky dolls: altitude and climb")
    assert(cockpit.readout({ kind = "space_station", x = 0, y = 0, z = 0, hold = {} }).altitude > 0, "in orbit")
    -- a lever leans with the throttle; the rack board lights a lamp for each station aboard
    local c = cockpit.build({}, dolls.by_id.jump_ship)
    local lever, board
    for _, mv in ipairs(c.moving) do if mv.motion[1][3] == "throttle" then lever = mv end end
    for _, st in ipairs(c.states) do if st.bind == "hold:space_station" then board = st end end
    local rest, ahead = cockpit.pose(lever, cockpit.readout(nil)), cockpit.pose(lever, { throttle = 1 })
    assert(math.abs(rest[10] - ahead[10]) > 0.1, "the lever turned")
    assert(cockpit.lit(board, { ["hold:space_station"] = 19 }) == 19 and cockpit.lit(board, { ["hold:space_station"] = 40 }) == 20)
    assert(cockpit.lit(board, {}) == 0)
    local bars
    for _, st in ipairs(c.states) do if st.fraction and st.bind == "speed" then bars = st end end
    assert(cockpit.lit(bars, { speed = 0.5 }) == math.floor(#bars.items / 2 + 0.5), "bars fill by fraction")
    local sweep
    for _, mv in ipairs(c.moving) do if mv.motion[1][3] == "time" then sweep = mv end end
    assert(cockpit.pose(sweep, { time = 1 })[1] ~= cockpit.pose(sweep, { time = 2 })[1], "the radar sweeps on")
    -- drawn: every part and lamp group, the lit lamps built once per count
    local state = {}
    local js = { kind = "jump_ship", x = 0, y = 0, z = 0, yaw = 0, speed = 0, hold = { space_station = 19, drop_ship = 1 }, auto = { target = 1 } }
    assert(cockpit.draw(state, dolls.by_id.jump_ship, { 0, 0, 0 }, 0, true, js, 1) == state.jump_ship)
    assert(cockpit.draw(state, dolls.by_id.jump_ship, { 0, 0, 0 }, 0.3, false, js, 2))
    for _, st in ipairs(state.jump_ship.states) do
      if st.bind == "hold:space_station" then assert(st.lit[19] and not st.lit[20], "nineteen lit") end
    end
  end,
  ["far from the range, positions are drawn about a floating origin"] = function()
    assert(not pcall(fk.gfx.origin, 0 / 0, 0, 0) and not pcall(fk.gfx.origin, 1, math.huge, 0))
    fk.gfx.origin(4096, 3.0e7, 0)
    local c = cockpit.build({}, dolls.by_id.jump_ship)
    fk.gfx.draw(c.shell, { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 4100, 3.0e7, 2, 1 })
    fk.gfx.light({ position = { 4100, 3.0e7, 0 }, color = { 1, 1, 1 }, intensity = 1, radius = 5 })
    fk.gfx.camera(mat4.identity(), mat4.perspective(1, 1, 0.1, 100))
    assert(not pcall(fk.gfx.draw, c.shell, { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0 / 0, 0, 0, 1 }), "not finite")
    fk.gfx.origin(0, 0, 0)
  end,
  ["a word longer than a screen's line breaks with a hyphen"] = function()
    local lines = cockpit.wrap({ "CONTINENTAL EXPLORER" }, 9, 4)
    assert(lines[1] == "CONTINEN-" and lines[2] == "TAL" and lines[3] == "EXPLORER", table.concat(lines, "|"))
    assert(table.concat(cockpit.wrap({ "ABC" }, 1, 5), "|") == "A|B|C", "one letter a line: no room for a hyphen")
  end,
  ["screens show what the doll knows, where they appear and as much as fits"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    sim.send("board", { id = chain.up() })
    sim.step(game)
    local lines = chain.screens()
    assert(lines[1][1] == "EXPLORATION WALKER" and lines[2][2] == "EMPTY" and lines[3][2]:find("LAND EXPLORER", 1, true))
    assert(#lines == 9 and lines[8][1] == "SENSORS", "the sensor screen (sensors.lua)")
    assert(lines[9][1] == "MAINTENANCE" and lines[9][2] == "ENGINES 100%", "the wear screen (living.lua)")
    local c = cockpit.build({}, dolls.by_id.walker)
    local eye = { 0, 0, 0 }
    local projection = mat4.perspective(math.rad(70), 16 / 9, 0.1, 1000)
    local ahead = { -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1 } -- looking along +z
    local seen, placed = cockpit.text(c, eye, lines, ahead, projection, 480, 270, { 1, 1, 1 })
    assert(seen == 3 and #placed >= 3 and placed[1][3] > 0, "all three screens in view, their lines placed for the labels to avoid")
    assert(cockpit.text(c, eye, lines, mat4.identity(), projection, 480, 270, { 1, 1, 1 }) == 0, "behind: none")
    assert(cockpit.text(c, eye, lines, ahead, projection, 24, 14, { 1, 1, 1 }) == 0, "too small to read")
    assert(cockpit.text(nil, eye, lines, ahead, projection, 480, 270, { 1, 1, 1 }) == 0)
    assert(cockpit.project({ 0, 0, -5 }, ahead, projection, 480, 270) == nil, "behind the eye")
    -- in the seat the head turns only so far from the doll's front
    game.helmet.yaw = 3
    game.input()
    assert(math.abs(game.helmet.yaw) <= cockpit.LOOK + 1e-9)
  end,
}

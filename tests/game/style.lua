-- interior-style spec: the Walker's insides in the Makers' shell with people's fittings: the corridor with its ribs,
-- pipes and light strips, each room's own surfaces and things, windows onto the world, signs by the doors, the crew's
-- mural, and paintings of the worlds landed on.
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
    local survival = require("survival")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 }) -- (the High level's lamps and shadows)
    t.frames(5)
    local found = survival.state().found -- two worlds landed on before this one, and an artifact
    found.worlds["11/2"], found.worlds["29/1"], found.artifacts["11/2"] = true, true, true
    press(t, "F", 2) -- into the Walker
    local w = chain.walking()
    local layout = interior.layout("walker")
    t.expect(layout.kind == "walker" and require("interior.style").of("walker"), "the Walker is styled")
    local function stand(x, z, yaw, pitch, shot)
      w = chain.walking()
      w.x, w.z = x, z
      game.helmet.yaw, game.helmet.pitch = yaw, pitch or -0.05
      t.frames(14) -- (the rooms stream in, a few a frame)
      t.screenshot(shot)
    end
    stand(0, 3, 0, -0.02, "style_corridor")
    local function room(room_type)
      for _, r in ipairs(layout.rooms) do
        if r.type == room_type then return r end
      end
    end
    local function visit(room_type, shot, turn, pitch)
      local r = room(room_type)
      stand(r.door.x + r.side * 1.6, r.door.z, r.side * math.pi / 2 + (turn or 0), pitch or -0.1, shot)
      return r
    end
    visit("galley", "style_galley")
    visit("galley", "style_mural", -1.1, 0)
    local q = visit("quarters", "style_quarters")
    stand(q.door.x + q.side * 6.5, q.door.z, -q.side * math.pi / 2, -0.02, "style_paintings") -- back towards the door
    visit("bath", "style_bath")
    visit("med bay", "style_med_bay")
    visit("engine room", "style_engine_room", 0, 0.1)
    visit("cargo deck", "style_cargo_deck")
    local g = room("galley")
    stand(q.door.x + q.side * 7.6, q.door.z, q.side * math.pi / 2, -0.35, "style_window") -- at the quarters' window, looking down
    stand(q.door.x + q.side * 2.2, q.z0 + 3.2, -q.side * math.pi / 2, -0.25, "style_keepsake") -- the nesting dolls on the desk shelf
    require("thieves").board(chain.find(chain.walking().doll))
    stand(0, 3, 0, -0.02, "style_alarm") -- boarders aboard: the lamps go red
    require("thieves").state().parties = {}
    local door = room("med bay").door
    stand(0, door.z - 2.2, door.side * 0.9, 0, "style_door") -- a doorway's arches and its sign, from the corridor
    local mesh, glow, blink = interior.room_mesh(layout, 1, function() return false end)
    t.expect(#mesh.indices > 0 and #glow.indices > 0, "the corridor has its fittings and light strips")
    local _, _, b = interior.room_mesh(layout, (function() for i, r in ipairs(layout.rooms) do if r.type == "med bay" then return i end end end)(),
      function() return false end)
    t.expect(#b[1].indices > 0 and #b[2].indices > 0 and blink, "the med bay's cabinet has blinking lights")
  end,
}

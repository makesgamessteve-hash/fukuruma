-- The bridges of the big dolls, made by hand (cockpits spec): what stands behind the seat in each doll's cabin, in
-- metres around the eye (x across, y up, z forward; floor at y0, the back wall at back). Each returns {parts, lights};
-- lights glow with the screens. The Walker's cab and the Drop Ship's flight deck have no room for more.
local STEEL, DARK, RAIL = { 0.74, 0.76, 0.8 }, { 0.42, 0.44, 0.48 }, { 0.84, 0.86, 0.89 }
local CYAN, AMBER, GREEN, RED = { 0.3, 0.8, 1 }, { 1, 0.65, 0.2 }, { 0.3, 1, 0.5 }, { 1, 0.3, 0.2 }

-- A crew station: a desk with a sloped top, a chair and a lit screen, facing +x (side 1) or -x (side -1).
local function station(parts, lights, x, y0, z, side, light)
  parts[#parts + 1] = { "taper", at = { x, y0 + 0.5, z }, size = { 0.9, 1.0, 1.6 }, top = { 0.7, 1.5 }, shift = { side * 0.1, 0 }, color = DARK }
  parts[#parts + 1] = { "box", at = { x - side * 0.9, y0 + 0.45, z }, size = { 0.5, 0.08, 0.5 }, color = STEEL } -- (the chair)
  parts[#parts + 1] = { "box", at = { x - side * 1.12, y0 + 0.8, z }, size = { 0.06, 0.6, 0.5 }, color = STEEL }
  parts[#parts + 1] = { "box", at = { x - side * 0.9, y0 + 0.22, z }, size = { 0.08, 0.44, 0.08 }, color = DARK }
  lights[#lights + 1] = { "box", at = { x + side * 0.25, y0 + 1.35, z }, size = { 0.06, 0.6, 1.2 }, color = light }
end

-- A round table with a hologram over it (glowing rings and a core).
local function holo_table(parts, lights, x, y0, z, r, light)
  parts[#parts + 1] = { "lathe", axis = "y", at = { x, y0, z }, stations = { { 0, r * 0.4 }, { 0.8, r * 0.3 }, { 0.9, r }, { 1.0, r } }, sides = 16, cap = true, color = DARK }
  parts[#parts + 1] = { "torus", at = { x, y0 + 1.0, z }, axis = "y", r = r, tube = 0.06, sides = 6, segments = 24, color = RAIL }
  lights[#lights + 1] = { "lathe", axis = "y", at = { x, y0 + 1.01, z }, stations = { { 0, r * 0.9 }, { 0.02, r * 0.9 } }, sides = 16, color = { 0.05, 0.25, 0.35 } }
  lights[#lights + 1] = { "torus", at = { x, y0 + 1.9, z }, axis = "y", r = r * 0.7, tube = 0.03, sides = 4, segments = 24, color = light }
  lights[#lights + 1] = { "torus", at = { x, y0 + 1.9, z }, axis = "z", r = r * 0.5, tube = 0.03, sides = 4, segments = 24, color = light }
end

-- A railing behind the seat's platform, open in the middle: the way from the corridor to the seat stays clear (as do
-- the 3 m in the middle of every bridge: everything else stands to the sides).
local function railing(parts, w, y0, z)
  for side = -1, 1, 2 do
    parts[#parts + 1] = { "box", at = { side * (w / 4 + 0.9), y0 + 1.0, z }, size = { w / 2 - 1.8, 0.06, 0.06 }, color = RAIL }
    for i = 0, 3 do parts[#parts + 1] = { "box", at = { side * (1.8 + i * (w / 2 - 1.8) / 3), y0 + 0.5, z }, size = { 0.06, 1.0, 0.06 }, color = RAIL } end
  end
end

return {
  -- The Jump Ship: a star map over a round table, the jump drive's pedestal with its glowing column, four crew stations.
  jump_ship = function(w, y0, back)
    local parts, lights = {}, {}
    railing(parts, 8, y0, -2.4)
    local mx = w / 4 + 1 -- (the star map stands to the right of the way in)
    holo_table(parts, lights, mx, y0, back + 5.5, 2.2, CYAN)
    for i = 1, 24 do -- stars in the map
      local a, r = i * 2.39996, 0.3 + (i * 37 % 17) / 17 * 1.4
      lights[#lights + 1] = { "box", at = { mx + math.cos(a) * r, y0 + 1.5 + (i % 5) * 0.15, back + 5.5 + math.sin(a) * r }, size = { 0.05, 0.05, 0.05 }, color = { 1, 0.95, 0.8 } }
    end
    parts[#parts + 1] = { "lathe", axis = "y", at = { -w / 2 + 3.5, y0, back + 3 }, stations = { { 0, 1.2 }, { 0.4, 1.0 }, { 0.5, 0.6 } }, sides = 12, cap = true, color = DARK }
    lights[#lights + 1] = { "lathe", axis = "y", at = { -w / 2 + 3.5, y0 + 0.5, back + 3 }, stations = { { 0, 0.35 }, { 4.5, 0.35 } }, sides = 10, color = { 0.7, 0.4, 1 } } -- (the drive)
    for _, at in ipairs({ { -w / 2 + 2, -4.5, 1 }, { w / 2 - 2, -4.5, -1 }, { -w / 2 + 2, back + 7.5, 1 }, { w / 2 - 2, back + 7.5, -1 } }) do
      station(parts, lights, at[1], y0, at[2], at[3], at[3] > 0 and CYAN or AMBER)
    end
    return parts, lights
  end,
  -- The Space Station: an operations table with the world below as a hologram, comms and traffic stations.
  space_station = function(w, y0, back)
    local parts, lights = {}, {}
    railing(parts, 6, y0, -2.4)
    holo_table(parts, lights, -w / 4, y0, back + 4.5, 1.8, GREEN)
    lights[#lights + 1] = { "ball", at = { -w / 4, y0 + 1.9, back + 4.5 }, r = 0.5, sides = 12, color = { 0.2, 0.5, 0.9 } } -- (the world)
    station(parts, lights, -w / 2 + 1.8, y0, -4, 1, GREEN)
    station(parts, lights, w / 2 - 1.8, y0, -4, -1, AMBER)
    station(parts, lights, w / 2 - 1.8, y0, back + 4, -1, CYAN)
    return parts, lights
  end,
  -- The Continental Explorer: a navigation table with the land ahead in relief, and the lift engines' station.
  continental_explorer = function(w, y0, back)
    local parts, lights = {}, {}
    railing(parts, 6, y0, -2.4)
    local tx = w / 4 + 0.5 -- (the navigation table to the right of the way in)
    parts[#parts + 1] = { "box", at = { tx, y0 + 0.45, back + 4.5 }, size = { 4, 0.9, 2.4 }, color = DARK }
    for i = 0, 15 do -- the terrain in relief
      local x, z = tx - 1.7 + (i % 4) * 1.13, back + 3.7 + (i // 4) * 0.53
      local h = 0.05 + ((i * 7) % 5) * 0.06
      lights[#lights + 1] = { "box", at = { x, y0 + 0.92 + h / 2, z }, size = { 1.0, h, 0.48 }, color = i % 3 == 0 and { 0.35, 0.22, 0.07 } or { 0.1, 0.35, 0.17 } }
    end
    station(parts, lights, -w / 2 + 2, y0, -4, 1, AMBER)
    station(parts, lights, w / 2 - 2, y0, -4, -1, RED)
    return parts, lights
  end,
  -- The Land Explorer: a chart table under a lamp, and the periscope that looks out over the city's walls.
  land_explorer = function(w, y0, back)
    local parts, lights = {}, {}
    parts[#parts + 1] = { "box", at = { -w / 4, y0 + 0.45, back + 3.5 }, size = { 2.4, 0.9, 1.6 }, color = { 0.35, 0.25, 0.16 } }
    lights[#lights + 1] = { "box", at = { -w / 4, y0 + 0.91, back + 3.5 }, size = { 2.2, 0.01, 1.4 }, color = { 0.6, 0.5, 0.3 } } -- (the lit chart)
    parts[#parts + 1] = { "strut", from = { w / 2 - 2, y0, back + 3 }, to = { w / 2 - 2, y0 + 5.5, back + 3 }, size = { 0.3, 0.3 }, color = STEEL }
    parts[#parts + 1] = { "box", at = { w / 2 - 2, y0 + 1.6, back + 3.3 }, size = { 0.5, 0.3, 0.4 }, color = DARK } -- (its eyepiece)
    station(parts, lights, -w / 2 + 1.8, y0, -3.5, 1, AMBER)
    return parts, lights
  end,
}

-- The bridges, made by hand (cockpits spec; crews spec: a station for each officer): what stands around the seat in
-- each doll's cabin, in metres around the eye (x across, y up, z forward; floor at y0, the back wall at back). Each
-- returns parts, lights (they glow with the screens) and stations: where the officers sit, in their order in
-- crews/<doll>.lua, {x, z, yaw} on the floor (yaw: the way they face, 0 forward, pi / 2 to +x).
local STEEL, DARK, RAIL = { 0.74, 0.76, 0.8 }, { 0.42, 0.44, 0.48 }, { 0.84, 0.86, 0.89 }
local CYAN, AMBER, GREEN, RED = { 0.3, 0.8, 1 }, { 1, 0.65, 0.2 }, { 0.3, 1, 0.5 }, { 1, 0.3, 0.2 }

-- A crew station: a desk with a sloped top, a chair and a lit screen, facing +x (side 1) or -x (side -1). Returns
-- where its officer sits.
local function station(parts, lights, x, y0, z, side, light)
  parts[#parts + 1] = { "taper", at = { x, y0 + 0.5, z }, size = { 0.9, 1.0, 1.6 }, top = { 0.7, 1.5 }, shift = { side * 0.1, 0 }, color = DARK }
  parts[#parts + 1] = { "box", at = { x - side * 0.9, y0 + 0.45, z }, size = { 0.5, 0.08, 0.5 }, color = STEEL } -- (the chair)
  parts[#parts + 1] = { "box", at = { x - side * 1.12, y0 + 0.8, z }, size = { 0.06, 0.6, 0.5 }, color = STEEL }
  parts[#parts + 1] = { "box", at = { x - side * 0.9, y0 + 0.22, z }, size = { 0.08, 0.44, 0.08 }, color = DARK }
  lights[#lights + 1] = { "box", at = { x + side * 0.25, y0 + 1.35, z }, size = { 0.06, 0.6, 1.2 }, color = light }
  return { x - side * 1.0, z, side * math.pi / 2 }
end

-- A station facing any way (yaw, as stations' yaw): the desk ahead of the chair, a screen on it.
local function desk(parts, lights, x, y0, z, yaw, light)
  local fx, fz = math.sin(yaw), math.cos(yaw)
  local dx, dz = x + fx * 0.75, z + fz * 0.75
  local wide = math.abs(fx) > 0.7
  parts[#parts + 1] = { "box", at = { dx, y0 + 0.38, dz }, size = wide and { 0.6, 0.76, 1.3 } or { 1.3, 0.76, 0.6 }, color = DARK }
  parts[#parts + 1] = { "box", at = { x, y0 + 0.45, z }, size = { 0.5, 0.08, 0.5 }, color = STEEL } -- (the chair)
  parts[#parts + 1] = { "box", at = { x - fx * 0.22, y0 + 0.8, z - fz * 0.22 }, size = wide and { 0.06, 0.6, 0.5 } or { 0.5, 0.6, 0.06 }, color = STEEL }
  lights[#lights + 1] = { "box", at = { dx, y0 + 0.78, dz }, size = wide and { 0.4, 0.03, 0.9 } or { 0.9, 0.03, 0.4 }, color = light } -- (a screen in the desk's top: the officer shows over it)
  return { x, z, yaw }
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
  -- The Jump Ship's Crown (crews spec): the command seat on a low dais, twelve officer stations in a horseshoe round it
  -- (open to the front, each officer facing the dais over a desk), the star map on a 6 m table before the forward
  -- glass, and the jump drive's pedestal behind the seat.
  jump_ship = function(w, y0, back)
    local parts, lights, stations = {}, {}, {}
    parts[#parts + 1] = { "lathe", axis = "y", at = { 0, y0 - 0.05, 0 }, stations = { { 0, 4.6 }, { 0.3, 4.4 } }, sides = 24, cap = true, color = STEEL } -- (the dais)
    lights[#lights + 1] = { "torus", at = { 0, y0 + 0.28, 0 }, axis = "y", r = 4.5, tube = 0.03, sides = 4, segments = 32, color = CYAN }
    local mz = 16 -- (the star map, before the forward glass)
    holo_table(parts, lights, 0, y0, mz, 3, CYAN)
    for i = 1, 36 do -- stars in the map
      local a, r = i * 2.39996, 0.3 + (i * 37 % 17) / 17 * 2.2
      lights[#lights + 1] = { "box", at = { math.cos(a) * r, y0 + 1.5 + (i % 5) * 0.18, mz + math.sin(a) * r }, size = { 0.06, 0.06, 0.06 }, color = { 1, 0.95, 0.8 } }
    end
    parts[#parts + 1] = { "lathe", axis = "y", at = { 0, y0, -6.5 }, stations = { { 0, 1.2 }, { 0.4, 1.0 }, { 0.5, 0.6 } }, sides = 12, cap = true, color = DARK }
    lights[#lights + 1] = { "lathe", axis = "y", at = { 0, y0 + 0.5, -6.5 }, stations = { { 0, 0.35 }, { 4.5, 0.35 } }, sides = 10, color = { 0.7, 0.4, 1 } } -- (the drive)
    local R = 9.5
    for k = 1, 12 do -- round from the front left to the front right, open ahead (70 to 290 degrees from the front)
      local a = math.rad(70 + (k - 1) * 220 / 11)
      local x, z = R * math.sin(a), R * math.cos(a)
      local yaw = math.atan(-x, -z) -- (facing the dais)
      stations[k] = desk(parts, lights, x, y0, z, yaw, k % 3 == 0 and AMBER or CYAN)
    end
    return parts, lights, stations
  end,
  -- The Space Station: an operations table with the world below as a hologram, comms and traffic stations.
  space_station = function(w, y0, back)
    local parts, lights = {}, {}
    railing(parts, 6, y0, -2.4)
    local tx, tz = -w / 4, back + 4.5
    holo_table(parts, lights, tx, y0, tz, 1.8, GREEN)
    lights[#lights + 1] = { "ball", at = { tx, y0 + 1.9, tz }, r = 0.5, sides = 12, color = { 0.2, 0.5, 0.9 } } -- (the world)
    station(parts, lights, w / 2 - 1.8, y0, back + 4, -1, CYAN)
    local stations = {}
    for k = 1, 8 do -- the eight officers round the operations table, each at a desk facing it
      local a = (k - 0.5) / 8 * 2 * math.pi
      stations[k] = desk(parts, lights, tx + math.sin(a) * 3.4, y0, tz + math.cos(a) * 3.4, a + math.pi, k % 2 == 0 and AMBER or GREEN)
    end
    return parts, lights, stations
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
    local stations = {} -- six stations in two rows along the sides
    for k, z in ipairs({ -1.5, -4, -6.5 }) do
      stations[#stations + 1] = station(parts, lights, -w / 2 + 2, y0, z, 1, k == 1 and AMBER or CYAN)
      stations[#stations + 1] = station(parts, lights, w / 2 - 2, y0, z, -1, k == 3 and RED or GREEN)
    end
    return parts, lights, stations
  end,
  -- The Land Explorer: a chart table under a lamp, and the periscope that looks out over the city's walls.
  land_explorer = function(w, y0, back)
    local parts, lights = {}, {}
    parts[#parts + 1] = { "box", at = { -w / 4, y0 + 0.45, back + 3.5 }, size = { 2.4, 0.9, 1.6 }, color = { 0.35, 0.25, 0.16 } }
    lights[#lights + 1] = { "box", at = { -w / 4, y0 + 0.91, back + 3.5 }, size = { 2.2, 0.01, 1.4 }, color = { 0.6, 0.5, 0.3 } } -- (the lit chart)
    parts[#parts + 1] = { "strut", from = { w / 2 - 2, y0, back + 3 }, to = { w / 2 - 2, y0 + 5.5, back + 3 }, size = { 0.3, 0.3 }, color = STEEL }
    parts[#parts + 1] = { "box", at = { w / 2 - 2, y0 + 1.6, back + 3.3 }, size = { 0.5, 0.3, 0.4 }, color = DARK } -- (its eyepiece)
    local stations = {
      station(parts, lights, -w / 2 + 1.8, y0, -3.5, 1, AMBER),
      station(parts, lights, w / 2 - 1.8, y0, -2.6, -1, CYAN),
      station(parts, lights, -w / 2 + 1.8, y0, -6.0, 1, GREEN),
    }
    return parts, lights, stations
  end,
  -- The Drop Ship's flight deck: the pilot and co-pilot beside the seat, the loadmaster and the engineer behind.
  drop_ship = function(w, y0, back)
    local parts, lights = {}, {}
    local stations = {
      desk(parts, lights, 3.2, y0, 0.4, 0, CYAN), desk(parts, lights, -3.2, y0, 0.4, 0, CYAN),
      station(parts, lights, w / 2 - 1.1, y0, back + 1.4, -1, AMBER), station(parts, lights, -w / 2 + 1.1, y0, back + 1.4, 1, GREEN),
    }
    return parts, lights, stations
  end,
  -- The Walker's cab: the co-pilot's chair beside the seat.
  walker = function(w, y0, back)
    local parts, lights = {}, {}
    return parts, lights, { desk(parts, lights, 3.0, y0, 0.6, 0, AMBER) }
  end,
}

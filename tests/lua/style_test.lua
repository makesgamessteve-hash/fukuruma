-- interior/style.lua (interior-style spec): which dolls are styled, a room's surfaces, height and window, what a
-- window keeps clear, the pictures, and the room meshes that come of it.
local interior = require("interior")
local style = require("interior.style")

local function room(kind, room_type)
  for i, r in ipairs(interior.layout(kind).rooms) do
    if r.type == room_type then return r, i end
  end
end

return {
  ["only dolls that name a style are styled"] = function()
    assert(style.of("walker") and style.of("walker").livery, "the Walker is the sample")
    assert(style.of("jump_ship") == nil and style.of(nil) == nil and style.of("nothing") == nil)
  end,
  ["surfaces, heights and windows follow the room's type"] = function()
    local galley, engine = room("walker", "galley"), room("walker", "engine room")
    local floor, clad, ceiling, shell = style.surfaces(galley)
    assert(floor[1] == 9 and clad[1] == 9 and ceiling[1] == 3 and shell[1] == 5, "a tiled galley in the shell")
    local _, bare = style.surfaces(engine)
    assert(bare == nil and style.height(engine) == 4.6, "the engine room: the bare shell, tall")
    local corridor = interior.layout("walker").rooms[1]
    assert(select(2, style.surfaces(corridor))[1] == 7, "the corridor: painted cladding")
    assert(interior.room_height(engine, style.of("walker")) == 4.6 and interior.room_height(engine, nil) == interior.HEIGHT)
    assert(interior.room_height({ low = true }, nil) == 2.4)
    local w = style.window(galley)
    assert(w and w[1] == (galley.side > 0 and "x1" or "x0") and math.abs(w[3] - w[2] - 3.2) < 1e-9 and w[4] == 1.05, "a window in the hull-side wall")
    assert(style.window(engine) == nil and style.window(corridor) == nil, "none in the engine room or the corridor")
  end,
  ["a window keeps the wall before it clear"] = function()
    local galley = room("walker", "galley")
    local w = galley.x1 - galley.x0
    assert(not style.keep(galley, { "box", at = { w / 2 - 0.3, 1.9, 0 }, size = { 0.6, 0.7, 6 } }), "the cupboards go")
    assert(style.keep(galley, { "box", at = { w / 2 - 0.45, 0.45, 0 }, size = { 0.9, 0.9, 6 } }), "the counter under the sill stays")
    assert(style.keep(galley, { "box", at = { w / 2 - 0.3, 1.9, 0 }, size = { 0.6, 0.7, 6 }, glow = true }), "lamps stay")
    assert(style.keep(room("walker", "engine room"), { "box", at = { 4, 1.9, 0 }, size = { 1, 1, 1 } }), "no window: all stays")
  end,
  ["pictures: a sign for each room, paintings for the worlds landed on, the mural"] = function()
    local quarters, galley, med = room("walker", "quarters"), room("walker", "galley"), room("walker", "med bay")
    local none = style.pictures(quarters, { worlds = {} }, 0.1)
    assert(#none == 1 and none[1][1] == 14 and none[1][7] == "door", "only the sign")
    local some = style.pictures(quarters, { worlds = { { 0.1, 0.2 }, { 0.3, 0.4 }, { 0.5, 0.6 }, { 0.7, 0.8 } } }, 0.1)
    assert(#some == 4 and some[2][1] == 12 and some[2][8] == 0.1 and some[2][9] == 0.2, "three frames, the latest worlds")
    local g = style.pictures(galley, {}, 0.1)
    assert(g[2][1] == 13 and g[2][7] == "side", "the mural")
    assert(#style.pictures(med, { worlds = { { 0.1, 0.2 } } }, 0.1) == 2 and #style.pictures(med, {}, 0.1) == 1)
    assert(#style.pictures({ type = "nothing", x0 = 0, x1 = 1, z0 = 0, z1 = 1 }, {}, 0) == 0)
  end,
  ["styled rooms: fittings, a door's status, blinking lights, and what was found"] = function()
    local layout = interior.layout("walker")
    local open = function() return false end
    local corridor, strips = interior.room_mesh(layout, 1, open)
    assert(#corridor.indices > 0 and #strips.indices > 0, "the corridor's ribs and pipes, and its light strips")
    local _, mi = room("walker", "med bay")
    local _, _, blink = interior.room_mesh(layout, mi, open)
    assert(#blink[1].indices > 0 and #blink[2].indices > 0, "two groups of blinking lights")
    local q, qi = room("walker", "quarters")
    local saved = interior.context
    interior.context = function() return { rev = 1, worlds = {}, artifacts = 0 } end
    local plain, glow0 = interior.room_mesh(layout, qi, open)
    interior.context = function() return { rev = 2, worlds = { { 0.2, 0.5 } }, artifacts = 2 } end
    local found, glow2 = interior.room_mesh(layout, qi, function(name) return name == q.name end)
    interior.context = saved
    assert(#found.indices > #plain.indices, "a painting for the world landed on")
    assert(#glow2.indices > #glow0.indices, "the artifacts glow on the sill")
    local unstyled = interior.room_mesh(interior.layout("land_explorer"), 2, open)
    assert(#unstyled.indices > 0, "the other dolls keep the plain look")
    assert(interior.context().rev == 0 or interior.context().worlds, "the context is always there")
  end,
  ["the corridor's ribs keep the doorways clear"] = function()
    local r = { z0 = 0, z1 = 12, open = { x1 = { { 3.9, 5.1 } } } }
    local with_door, without = style.corridor(r, 3.2), style.corridor({ z0 = 0, z1 = 12 }, 3.2)
    assert(#with_door < #without, "no rib post in front of a door")
  end,
}

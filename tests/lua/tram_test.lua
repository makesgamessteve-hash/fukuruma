-- tram.lua (interior-transit spec): a car waits at every stop, riding a car carries the Commander, and the visor points
-- the way the journal asks: the mission board, the tram, the Jump Ship's ramp.
local interior = require("interior")
local tram = require("tram")

return {
  ["a car waits at every stop, beyond it along the line"] = function()
    local layout = interior.layout("harbour")
    local stops = tram.stops(layout)
    assert(#stops == 2 and stops[1].stop == "corridor", "the corridor's stop and the berth's")
    local c = tram.car_at(layout, stops[1])
    assert(c[3] == -1 and c[2] == stops[1][3] - tram.BACK, "towards the berth")
    local b = tram.car_at(layout, stops[2])
    assert(b[3] == 1 and b[2] == stops[2][3] + tram.BACK, "back towards the corridor")
    assert(tram.stops(interior.layout("walker")) == nil, "no tram in a small doll")
    local state = {}
    assert(tram.draw(state, layout, { x = 0, y = 0, z = 0, yaw = 0 }, { x = 0, z = 90 }) == 2, "both cars wait")
    assert(tram.draw(state, layout, { x = 0, y = 0, z = 0, yaw = 0 }, { x = 0, z = -3, ride = { -4, -32999, 33000 } }) == 2,
      "riding: one left with the Commander, the other waits at the berth")
    assert(tram.draw({}, interior.layout("walker"), { x = 0, y = 0, z = 0, yaw = 0 }, { x = 0, z = 0 }) == 0)
  end,
  ["the visor points to the board, then the tram, then the boarding lift"] = function()
    local layout = interior.layout("harbour")
    local w = { x = 0, z = 90 }
    assert(tram.waypoint(layout, w, "harbour", nil)[3] == "MISSION BOARD", "no contract yet")
    assert(tram.waypoint(layout, w, "harbour", { name = "x" })[3] == "TRAM", "a contract: to the tram")
    w.z = -32997
    assert(tram.waypoint(layout, w, "harbour", { name = "x" })[3] == "BOARDING LIFT", "at the berth: the boarding lift")
    assert(tram.waypoint(layout, w, "jump_ship", { name = "x" }) == nil, "only at Harbour")
    assert(tram.waypoint(layout, { x = 0, z = 0, ride = {} }, "harbour", {}) == nil, "not while riding")
    assert(tram.waypoint(layout, nil, "harbour", {}) == nil)
  end,
}

-- transit.lua (interior-transit spec: the way between two dolls is seen).
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local transit = require("transit")

return {
  ["changing dolls flies from the old eye to the new one, dark at both ends; nothing for a co-pilot, off, or a doll set out alone"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local state, now, on = { eye = { 0, 10, 0 } }, 0, true
    transit.listen(state, function() return now end, function() return on end)
    local up = chain.find(chain.up())
    local seat = { 0, 10, 10000 }
    sim.send("board", { id = up.id })
    sim.step(game)
    assert(transit.busy(state), "the controls rest")
    local eye, yaw, pitch = transit.view(state, seat, now)
    assert(eye[3] == 0 and math.abs(yaw) < 1e-9 and math.abs(pitch) < 1e-9, "it starts where they were, facing where to")
    local total = transit.SHORTEST + 10000 / 5000
    now = total / 2
    eye = transit.view(state, seat, now)
    assert(math.abs(eye[3] - 5000) < 1e-6, "half way at half time")
    transit.overlay(state, 480, 270, now)
    now = total
    assert(transit.view(state, seat, now) == nil and not transit.busy(state), "there")
    transit.overlay(state, 480, 270, now)
    sim.send("deploy", { kind = "exosuit" }) -- (out beside the Walker, the Commander still in it, if it holds one)
    sim.emit("deploy", { id = 999, kind = "exosuit" })
    sim.emit("board", { id = up.id, kind = up.kind, player = 2 })
    sim.step(game)
    assert(transit.view(state, seat, now) == nil and not transit.busy(state), "no way for a doll set out alone")
    sim.emit("deploy", { id = chain.current().id, kind = chain.current().kind }) -- (launched out of a berth, aboard)
    sim.step(game)
    transit.view(state, seat, now)
    assert(state.cruise and state.cruise.line:find("LAUNCHING", 1, true) and not state.way, "a launch: behind a dark screen")
    transit.overlay(state, 480, 270, now)
    now = now + transit.CRUISE
    transit.overlay(state, 480, 270, now)
    assert(not transit.busy(state), "over")
    on = false
    sim.emit("dock", { kind = "jump_ship", id = 1 })
    sim.emit("survey", { place = 1, moved = true })
    sim.emit("board", { id = chain.current().id, kind = chain.current().kind })
    sim.step(game)
    assert(not transit.busy(state), "off (the sandbox, VR): nothing")
    sim.reset()
    actions.reset()
    game.init()
  end,
}

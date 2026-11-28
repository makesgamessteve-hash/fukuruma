-- A thread of the spacefarers (story-threads spec): "The Wreck". After a rival ship has visited, a distress call: one of
-- theirs went down on this world (the wreck goes onto the sensors, 400 to 700 m away). At the wreck its log names the
-- star its crew was making for; there, they left a cache (credits). Simulation state: the thread's table; the wreck is a
-- hazard of the world.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")

sensors.HAZARDS.wreck = { signature = "EM", size = { 60, 60 }, stealth = 0.3, name = "WRECK" }

return {
  id = "the_wreck",
  name = "THE WRECK",
  steps = {
    { id = "distress", text = "A DISTRESS CALL: A RIVAL SHIP WENT DOWN NEAR HERE. THE WRECK IS ON THE SENSORS.",
      when = function() return require("rivals").state().visits >= 1 and chain.on_foot() end,
      on = function(ctx)
        local p, rng = chain.suit(), fk.rng("wreck", ctx.world)
        local a, r = rng:float() * 2 * math.pi, 400 + rng:float() * 300
        local w = sensors.place("wreck", p.x + r * fk.math.cos(a), p.z + r * fk.math.sin(a), 60)
        w.yaw = rng:float() * 6.28
        ctx.state.wreck, ctx.state.world = { w.x, w.z }, ctx.world
        sensors.state().contacts["told-wreck"] = { id = -1, tick = sim.tick, x = w.x, z = w.z, size = 60, kind = "wreck", by = "rivals" }
      end },
    { id = "log", text = "THE WRECK'S LOG: ITS CREW WAS MAKING FOR STAR %s. SALVAGE TAKEN ABOARD.",
      when = function(ctx)
        local p, w = chain.suit(), ctx.state.wreck
        local dx, dz = p.x - w[1], p.z - w[2]
        return ctx.world == ctx.state.world and chain.on_foot() and dx * dx + dz * dz < 40 * 40
      end,
      on = function(ctx)
        ctx.state.star = ctx.pick_star()
        local g = require("economy").state().goods
        g.ore, g.tools = g.ore + 3, g.tools + 2
      end },
    { id = "cache", text = "STAR %s: THE WRECK'S CREW LEFT A CACHE HERE. 100 CREDITS.",
      when = function(ctx) return ctx.state.star and ctx.system == ctx.state.star.seed end,
      on = function() local e = require("economy").state() e.credits = e.credits + 100 end },
  },
}

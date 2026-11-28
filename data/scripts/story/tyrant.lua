-- A thread of the natives (story-threads spec): "The Tyrant". In a village the Commander hears of a tyrant who rules
-- the natives from a stronghold (the world's last settlement); the stronghold goes onto the sensors; there the tyrant
-- waits, and a talk decides it:
--   free the people (only when the natives trust the Commander: curious or better): the tyrant flees; the natives'
--     reputation rises, and they give an exotic sample;
--   pay tribute (30 credits): the tyrant lets the Commander be; the natives think less of them;
--   stand against the tyrant behind the suit's shield: the tyrant backs down; without the shield, the guards' spears.
-- Simulation state: the thread's own table (story.progress) and the tyrant, a hazard of the world.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")

sensors.HAZARDS.tyrant = { signature = "bio", size = { 2, 2 }, stealth = 0.5, name = "TYRANT" }
sensors.HAZARDS.stronghold = { signature = "thermal", size = { 30, 30 }, stealth = 1, name = "STRONGHOLD" }

local thread = { id = "the_tyrant", name = "THE TYRANT" }

thread.TRIBUTE = 30   -- credits
thread.REACH = 4      -- metres to talk to the tyrant
thread.HEARD = 80     -- metres from a village where the rumours are heard

local function tyrant()
  for _, h in ipairs(sensors.hazards()) do
    if h.kind == "tyrant" and not h.deposed then return h end
  end
end

local function state() return require("story").progress(thread.id) end

local function decide(outcome)
  local s = state()
  s.outcome = outcome
  local h = tyrant()
  if outcome ~= "tribute" and h then h.deposed = true end
  require("dialogue").state().open = nil
end

require("dialogue").register("tyrant", { start = {}, nodes = {
  tyrant = {
    text = "A towering native in a crown of bone looks down at the suit. 'Kneel, star-walker, or be gone.'",
    options = function()
      local f = require("settlements").faction()
      local attitude = require("factions").attitude(f)
      local out = {}
      if attitude == "curious" or attitude == "trading" then
        out[#out + 1] = { "The people stand with me. Leave.", act = function()
          decide("freed")
          require("factions").change(f, 40)
          local samples = require("economy").state().samples
          samples.exotic = (samples.exotic or 0) + 1
        end }
      end
      out[#out + 1] = { "Pay tribute (" .. thread.TRIBUTE .. " credits).", act = function()
        local e = require("economy").state()
        if e.credits < thread.TRIBUTE then return end
        e.credits = e.credits - thread.TRIBUTE
        decide("tribute")
        require("factions").change(f, -10)
      end }
      out[#out + 1] = { "Stand against the tyrant.", act = function()
        if require("survival").state().shield then
          decide("challenged")
          require("factions").change(f, 20)
        else -- the guards' spears: the talk ends, the tyrant stays
          require("survival").hurt(0.3)
          local p = chain.suit()
          sim.emit("spear", { position = { p.x, p.y + 1.5, p.z }, strength = 1 })
          require("dialogue").state().open = nil
        end
      end }
      out[#out + 1] = { "Walk away." }
      return out
    end },
} })

-- The hand (chain.hands): on foot near the tyrant, F talks.
thread.hand = {
  hint = function()
    local h, p = tyrant(), chain.suit()
    if not h or not chain.on_foot() or state().outcome or require("dialogue").open() then return nil end
    local dx, dz = h.x - p.x, h.z - p.z
    return dx * dx + dz * dz < thread.REACH * thread.REACH and "TALK TO THE TYRANT" or nil
  end,
  act = function()
    if not thread.hand.hint() then return end
    require("dialogue").menu("tyrant", "tyrant")
    local h = tyrant()
    sim.emit("talk", { position = { h.x, chain.ground(h.x, h.z) + 2.2, h.z }, strength = 0.4 })
  end,
}

thread.steps = {
  { id = "rumour", text = "THE NATIVES WHISPER OF A TYRANT WHO RULES THEM. THE STRONGHOLD IS ON THE SENSORS.",
    when = function(ctx)
      local settlements = require("settlements")
      if not settlements.habitable() or not chain.on_foot() then return false end
      local p = chain.suit()
      for _, s in ipairs(settlements.of(ctx.world)) do
        local dx, dz = s.x - p.x, s.z - p.z
        if dx * dx + dz * dz < thread.HEARD * thread.HEARD then return true end
      end
      return false
    end,
    on = function(ctx)
      local list = require("settlements").of(ctx.world)
      local s = list[#list] -- (the stronghold)
      ctx.state.world = ctx.world
      sensors.place("tyrant", s.x + 4, s.z, 2)
      sensors.state().contacts["told-stronghold"] = { id = -1, tick = sim.tick, x = s.x, z = s.z, size = 30, kind = "stronghold", by = "natives" }
    end },
  { id = "confront", text = function(ctx)
      return ({ freed = "THE TYRANT FLEES. THE NATIVES ARE FREE, AND THEY WILL NOT FORGET IT.",
        tribute = "THE TYRANT TAKES THE TRIBUTE. THE NATIVES WATCH IN SILENCE.",
        challenged = "BEHIND THE SHIELD, THE COMMANDER STANDS FIRM. THE TYRANT BACKS DOWN." })[ctx.state.outcome]
    end,
    when = function(ctx) return ctx.state.outcome ~= nil end },
}

return thread

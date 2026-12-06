-- Fast-forward (fast-forward spec): while the doll the Commander sits in flies on autopilot, alone (no co-op link),
-- the engine runs more ticks per frame (fk.sim.speed). U cycles 1x, 2x, 4x; J skips to the arrival at 16x with the view
-- dimmed. Anything that needs the Commander drops it back to 1x. It changes how fast the simulation runs, never its state.
local sim = require("fk.sim")
local chain = require("chain")
local net = require("net")
local living = require("living")

local warp = { LEVELS = { 1, 2, 4 }, SKIP = 16, level = 1, skipping = false, warned = 0 }

-- What needs the Commander (simulation events): the speed goes back to 1x at once, within the frame.
warp.STOP = { "arrived", "hazard_stop", "too_steep", "alerted", "noticed", "breach", "theft", "raid", "boarders", "hit",
  "hail", "rival", "story", "sibling_log", "death", "collapse" }

function warp.allowed()
  return not net.active() and chain.current().auto ~= nil
end

local function apply()
  sim.speed = warp.skipping and warp.SKIP or warp.LEVELS[warp.level]
end

function warp.stop()
  warp.level, warp.skipping = 1, false
  apply()
end

-- After sim.reset (a new game or a load): its listeners are gone.
function warp.install()
  warp.stop()
  for _, name in ipairs(warp.STOP) do sim.listen(name, warp.stop) end
end

-- U: the next level (true when it changed).
function warp.cycle()
  if not warp.allowed() then return false end
  warp.level, warp.skipping = warp.level % #warp.LEVELS + 1, false
  apply()
  return true
end

-- J: skip to the arrival, or stop skipping (true when it changed).
function warp.skip()
  if not warp.allowed() then return false end
  warp.skipping = not warp.skipping
  if not warp.skipping then warp.level = 1 end
  apply()
  return true
end

-- Each frame, before the ticks: the autopilot ended, a co-op link opened or a new need warning shows: back to 1x.
function warp.update()
  local warned = #living.warnings()
  if sim.speed > 1 and (not warp.allowed() or warned > warp.warned) then warp.stop() end
  warp.warned = warned
end

return warp

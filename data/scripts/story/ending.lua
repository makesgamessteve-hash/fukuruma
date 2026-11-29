-- The ending (CONCEPT 3.2, M19): Harbour's bridge. The carving in the concourse's front wall stays sealed until the
-- search is over; then it opens onto the Makers' bridge, where the sibling sits in the seat Harbour will not let them
-- leave while it is awake. At the seat the Commander chooses:
--   take: take the seat, so the sibling walks free (Harbour, knowing two of the family, lets them both go in turn);
--   wake: wake Harbour together and go on with the survey the Makers never finished (the jump drives reach twice as far);
--   free: pull the sibling out and leave Harbour asleep (the Survey pays half as much again for its contracts).
-- An epilogue follows; the contracts go on (free play). Simulation state: story.state().ending.
local sim = require("fk.sim")
local chain = require("chain")
local interior = require("interior")
local S = require("strings").t

local ending = {}

local function story() -- (the story's state; empty when there is no game, e.g. the universe asked on its own)
  local st = require("story")
  return st.id and sim.alive(st.id) and st.state() or { threads = {} }
end

-- Whether the search is over (its last log read).
function ending.ready()
  local search = require("story.search")
  local pr = story().threads[search.id]
  return story().sibling ~= nil and pr ~= nil and pr.step > #search.steps
end

function ending.chosen() return story().ending end

-- Whether the sibling still sits in the seat (before the choice, and after waking Harbour together).
function ending.seated() return ending.chosen() == nil or ending.chosen() == "wake" end

local function sibling_name() return S("search.name." .. (story().sibling or "mira")) end

function ending.install()
  local dialogue = require("dialogue")
  chain.locked = function(kind, name) return kind == "harbour" and name == interior.BRIDGE.name and not ending.ready() end
  chain.fixtures.throne = {
    hint = function() return ending.seated() and S("ending.hint", sibling_name()) or S("ending.hint_empty") end,
    act = function() if not dialogue.open() then dialogue.menu("ending", ending.chosen() and "after" or "meet") end end,
  }
  local function choose(which)
    return function()
      story().ending = which
      sim.emit("ending", { choice = which, strength = 1 })
      require("survival").state().found.threads.the_eighth_doll = true
    end
  end
  dialogue.register("ending", { start = {}, nodes = {
    meet = { text = function() return S("ending.meet", sibling_name()) end, options = {
      { S("ending.take"), go = "take", act = choose("take") },
      { S("ending.wake"), go = "wake", act = choose("wake") },
      { S("ending.free"), go = "free", act = choose("free") },
      { S("ending.later") },
    } },
    take = { text = function() return S("ending.epilogue.take", sibling_name()) end, options = { { S("ending.go_on") } } },
    wake = { text = function() return S("ending.epilogue.wake", sibling_name()) end, options = { { S("ending.go_on") } } },
    free = { text = function() return S("ending.epilogue.free", sibling_name()) end, options = { { S("ending.go_on") } } },
    after = { text = function() return S("ending.after." .. ending.chosen(), sibling_name()) end, options = { { S("ending.go_on") } } },
  } })
  local universe = require("universe")
  universe.reach_bonus = function() return ending.chosen() == "wake" and 2 or 1 end
  require("contracts").pay_bonus = function() return ending.chosen() == "free" and 1.5 or 1 end
end

-- Draws the sibling (presentation): in the seat on the bridge, or, once free, walking the concourse. place(x, y, z) ->
-- the world point of a point of Harbour's main deck; yaw: Harbour's.
function ending.draw(model, place, yaw, t, pose)
  if not (model and story().sibling) then return 0 end
  local mat4, b = require("mat4"), interior.BRIDGE
  local hall
  for _, r in ipairs(interior.layout("harbour").rooms) do if r.name == b.name then hall = r end end
  local x, y, z, a
  if ending.seated() then
    x, y, z, a = b.door, 0.9, (hall.z0 + hall.z1) / 2 + 1.2, math.pi + yaw -- (sitting, facing the carving)
  else -- (free: walking the concourse to and fro before the board)
    local s = (t * 1.1) % 24
    if s > 12 then s = 24 - s end
    x, y, z, a = -6 + s, 0, hall.z0 - 9, (t * 1.1 % 24 > 12 and -1 or 1) * math.pi / 2 + yaw
  end
  local p = place(x, y, z)
  local c, sn, k = math.cos(a) * 0.5, math.sin(a) * 0.5, 0.5
  fk.gfx.draw(model, { c, 0, -sn, 0, 0, k, 0, 0, sn, 0, c, 0, p[1], p[2], p[3], 1 },
    { pose = pose, color = { 0.95, 0.7, 0.3 }, indoor = true })
  return 1
end

return ending

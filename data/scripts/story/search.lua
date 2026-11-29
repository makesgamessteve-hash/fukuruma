-- The main thread (CONCEPT 3.2): "The Search". The Commander's sibling (Mira or Castor, story.state().sibling) left
-- their chain behind them, doll by doll, largest first. After the first contract is handed in, a message waits: the
-- coordinates of a dormant Jump Ship. Each find is in another star, found with the doll of its own scale, and holds a
-- log (shown, and spoken once the voices are made) and the way to the next:
--   1 their Jump Ship: arriving in its system;          2 their Space Station: at a station's controls there;
--   3 their Continental Explorer: down at the ground there;   4 their Land Explorer: in a Land Explorer or lower there;
--   5 their Walker: on foot, at it (on the sensors);    6 their Exosuit, empty, beside it. The last log points home.
-- Simulation state: the thread's table (stars, the place of the Walker). Only story games have a sibling to look for.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")
local S = require("strings").t

sensors.HAZARDS.sibling_walker = { signature = "EM", size = { 72, 72 }, stealth = 0.2, name = "AN EXPLORATION WALKER" }
sensors.HAZARDS.sibling_suit = { signature = "EM", size = { 3.6, 3.6 }, stealth = 0.2, name = "AN EXOSUIT" }

local search = { id = "the_search", name = "THE SEARCH", FIND = 150, SUIT = 14 }

local function sibling() return require("story").state().sibling end

local function name(star) return star and require("gen.systems").generate(require("universe").star(star.sector, star.seed)).name:upper() or "?" end
search.star_name = name

local function low(kinds) -- the Commander is in one of these kinds of doll (or walking inside one)
  local c = chain.current()
  for _, k in ipairs(kinds) do if c.kind == k then return true end end
  return false
end

-- Opens log n in the log reader (dialogue.lua's menus).
local function log(n)
  local dialogue = require("dialogue")
  if not dialogue.open() then dialogue.menu("log", "log", { n = n }) end
  sim.emit("sibling_log", { n = n, strength = 0.5 })
end

local function next_star(ctx) ctx.state.star = ctx.pick_star() end

local function there(ctx) return sibling() and ctx.state.star and ctx.system == ctx.state.star.seed end

search.steps = {
  { id = "message", text = function() return S("search.message", S("search.name." .. sibling())) end,
    when = function() return sibling() ~= nil and (require("contracts").state().done or 0) >= 1 end,
    on = next_star },
  { id = "jump_ship", text = function() return S("search.found", S("search.doll.jump_ship")) end,
    when = function(ctx) return there(ctx) end, on = function(ctx) log(1) next_star(ctx) end },
  { id = "space_station", text = function() return S("search.found", S("search.doll.space_station")) end,
    when = function(ctx) return there(ctx) and low({ "space_station" }) end, on = function(ctx) log(2) next_star(ctx) end },
  { id = "continental_explorer", text = function() return S("search.found", S("search.doll.continental_explorer")) end,
    when = function(ctx) return there(ctx) and low({ "continental_explorer", "land_explorer", "walker", "exosuit", "drop_ship" }) end,
    on = function(ctx) log(3) next_star(ctx) end },
  { id = "land_explorer", text = function() return S("search.found", S("search.doll.land_explorer")) end,
    when = function(ctx) return there(ctx) and low({ "land_explorer", "walker", "exosuit" }) end,
    on = function(ctx) log(4) next_star(ctx) end },
  { id = "walker", text = function() return S("search.found", S("search.doll.walker")) end,
    when = function(ctx)
      if not there(ctx) then return false end
      local st = ctx.state
      if st.world ~= ctx.world then -- (on the first world reached there: their Walker, out from the site, on the sensors)
        local rng = fk.rng("search-walker", ctx.world)
        local a, r = rng:float() * 2 * math.pi, 600 + rng:float() * 500
        local w = sensors.place("sibling_walker", r * fk.math.cos(a), r * fk.math.sin(a), 72)
        sensors.place("sibling_suit", w.x + search.SUIT, w.z, 3.6)
        st.world, st.walker = ctx.world, { w.x, w.z }
      end
      local p = chain.suit()
      local dx, dz = p.x - st.walker[1], p.z - st.walker[2]
      return chain.on_foot() and dx * dx + dz * dz < search.FIND * search.FIND
    end, on = function() log(5) end },
  { id = "exosuit", text = function() return S("search.found", S("search.doll.exosuit")) end,
    when = function(ctx)
      local st = ctx.state
      if ctx.world ~= st.world or not chain.on_foot() then return false end
      local p = chain.suit()
      local dx, dz = p.x - (st.walker[1] + search.SUIT), p.z - st.walker[2]
      return dx * dx + dz * dz < 6 * 6
    end, on = function() log(6) end },
}

-- The journal's line for the search, or nil (no sibling, or not begun).
function search.objective()
  if not sibling() then return nil end
  local pr = require("story").state().threads[search.id]
  local step = pr and pr.step or 1
  if step == 1 then return nil end
  local hints = { nil, "search.goal.jump_ship", "search.goal.space_station", "search.goal.continental_explorer",
    "search.goal.land_explorer", "search.goal.walker", "search.goal.exosuit" }
  if not hints[step] then
    local chosen = require("story").state().ending
    return S(chosen and "search.goal.after" or "search.goal.home")
  end
  return S(hints[step], name(pr.star))
end

-- The log reader: log n's text, signed.
function search.install()
  local dialogue = require("dialogue")
  dialogue.register("log", { start = {}, nodes = { log = {
    text = function(o) return S("search.log." .. o.n, S("search.name." .. (sibling() or "mira"))) end,
    options = { { S("search.close") } } } } })
end

-- Draws their Walker and their empty Exosuit where they stand (presentation).
function search.draw(state, eye, suit_model)
  local pr = sibling() and require("story").state().threads[search.id]
  if not (pr and pr.walker and sensors.state().world == pr.world) then return 0 end
  local x, z = pr.walker[1], pr.walker[2]
  local dx, dz = x - eye[1], z - eye[3]
  if dx * dx + dz * dz > 4000 * 4000 then return 0 end
  local hull, mat4, def = require("dolls.hull"), require("mat4"), require("dolls").by_id.walker
  if not state.mesh then
    local parts = {}
    for _, p in ipairs(def.hull) do
      local q = {}
      for k, v in pairs(p) do q[k] = v end
      if not p.glow then q.color = { p.color[1] * 0.8, p.color[2] * 0.82, p.color[3] * 0.86 } end -- (weathered, its lights out; not dark: visual-style)
      if not p.glow then parts[#parts + 1] = q end
    end
    state.mesh = fk.gfx.mesh(hull.build(parts, def.size_m))
  end
  local y = chain.ground(x, z)
  fk.gfx.draw(state.mesh, mat4.multiply(mat4.translation(x, y, z), mat4.rotation_y(2.2)), { roughness = 0.7, metalness = 0.3 })
  if suit_model then -- the suit, empty, kneeling (lowered into the ground a little), facing the Walker
    local sx = x + search.SUIT
    fk.gfx.draw(suit_model, mat4.multiply(mat4.translation(sx, chain.ground(sx, z) - 0.6, z), mat4.rotation_y(-math.pi / 2)),
      { color = { 0.5, 0.5, 0.55 } })
  end
  return 1
end

return search

-- Secrets (secrets spec, M21): finds that only the Exosuit's close sensors resolve (small and hidden: a walk and a
-- ping find them, the big dolls never do). Each world has two caches and a Maker shard; a story game's worlds also
-- hold one of the sibling's field notes. F within reach takes one:
--   a cache: what a crew hid and never came back for (credits and goods);
--   a Maker shard: an exotic sample and a line of the Makers' lore;
--   a field note: a line of the sibling's notes (the search's lore, in order).
-- The lore read goes into the codex. Simulation: hazards of the world (a sensors world hook); taken ones are removed.
local sim = require("fk.sim")
local chain = require("chain")
local sensors = require("sensors")
local S = require("strings").t

local secrets = { REACH = 3, LORE = 8, NOTES = 8 }

sensors.HAZARDS.cache = { signature = "EM", size = { 0.3, 0.3 }, stealth = 0.8, name = "A HIDDEN CACHE" }
sensors.HAZARDS.shard = { signature = "exotic", size = { 0.2, 0.2 }, stealth = 0.8, name = "A MAKER SHARD" }
sensors.HAZARDS.note = { signature = "EM", size = { 0.1, 0.1 }, stealth = 0.6, name = "A FIELD NOTE" }

local function in_story() local st = require("story") return st.id and sim.alive(st.id) and st.state().sibling ~= nil end

-- Adds world key's secrets (200 m to 2.5 km out).
function secrets.populate(key, list, next_id)
  local rng = fk.rng("secrets", key)
  local function add(kind)
    local r, a = 200 + rng:float() * 2300, rng:float() * 2 * math.pi
    local x, z = r * fk.math.cos(a), r * fk.math.sin(a)
    list[#list + 1] = { id = next_id(), kind = kind, x = x, z = z, hx = x, hz = z, size = sensors.HAZARDS[kind].size[1], phase = 0 }
  end
  add("cache") add("cache") add("shard")
  if in_story() then add("note") end
end

local function near()
  if not chain.on_foot() then return nil end
  local p = chain.suit()
  for i, h in ipairs(sensors.hazards()) do
    if h.kind == "cache" or h.kind == "shard" or h.kind == "note" then
      local dx, dz = h.x - p.x, h.z - p.z
      if dx * dx + dz * dz < secrets.REACH * secrets.REACH then return h, i end
    end
  end
end
secrets.near = near

local function found()
  local f = require("survival").state().found
  f.lore = f.lore or {}
  return f.lore
end

-- How many lines of each lore have been read: makers, notes.
function secrets.read()
  local m, n = 0, 0
  for k in pairs(found()) do if k:sub(1, 6) == "makers" then m = m + 1 else n = n + 1 end end
  return m, n
end

-- Takes secret h (index i in the world's list): its reward, its lore, and it is gone.
function secrets.take(h, i)
  local e = require("economy").state()
  local text
  if h.kind == "cache" then
    local rng = fk.rng("cache", h.id)
    local credits = 40 + rng:range(0, 8) * 10
    e.credits = e.credits + credits
    local goods = { "ore", "spice", "crystal", "tools" }
    local g = goods[rng:range(1, 4)]
    e.goods[g] = e.goods[g] + 2
    text = S("secret.cache", credits, g:upper())
  else
    local m, n = secrets.read()
    local lore, k = h.kind == "shard" and "makers" or "notes", h.kind == "shard" and m or n
    local line = k % (h.kind == "shard" and secrets.LORE or secrets.NOTES) + 1
    found()[lore .. line] = true
    if h.kind == "shard" then e.samples.exotic = (e.samples.exotic or 0) + 1 end
    text = h.kind == "shard" and S("lore.makers." .. line) or S("lore.notes." .. line, S("search.name." .. require("story").state().sibling))
  end
  table.remove(sensors.hazards(), i)
  local contacts = sensors.state().contacts
  for k, c in pairs(contacts) do if c.id == h.id then contacts[k] = nil end end -- (gone from the sensors too)
  sim.emit("secret", { position = { h.x, chain.ground(h.x, h.z) + 0.5, h.z }, kind = h.kind, strength = 0.6 })
  local dialogue = require("dialogue")
  if not dialogue.open() then dialogue.menu("lore", "lore", { text = text }) end
end

function secrets.install()
  local present = false
  for _, f in ipairs(sensors.world_hooks) do present = present or f == secrets.populate end
  if not present then sensors.world_hooks[#sensors.world_hooks + 1] = secrets.populate end
  chain.hands[#chain.hands + 1] = {
    hint = function()
      local h = near()
      return h and S("hint.secret." .. h.kind) or nil
    end,
    act = function()
      local h, i = near()
      if h then secrets.take(h, i) end
    end,
  }
  require("dialogue").register("lore", { start = {}, nodes = { lore = { text = function(o) return o.text end, options = { { S("search.close") } } } } })
end

-- Draws the secrets near eye (presentation): a battered crate, a shard of glowing glass, a folded note in a tin.
function secrets.draw(state, eye, now)
  local hull, mat4 = require("dolls.hull"), require("mat4")
  if not state.cache then
    state.cache = fk.gfx.mesh(hull.build({ { "box", at = { 0, 0.25, 0 }, size = { 0.7, 0.5, 0.5 }, color = require("look").lift({ 0.4, 0.36, 0.28 }) },
      { "box", at = { 0, 0.51, 0 }, size = { 0.74, 0.04, 0.54 }, color = { 0.6, 0.35, 0.15 } } }, 1))
    state.shard = fk.gfx.mesh(hull.build({ { "taper", at = { 0, 0.4, 0 }, size = { 0.25, 0.8, 0.25 }, top = { 0.05, 0.05 }, color = { 0.4, 0.9, 1 } } }, 1))
    state.note = fk.gfx.mesh(hull.build({ { "box", at = { 0, 0.05, 0 }, size = { 0.3, 0.1, 0.2 }, color = { 0.75, 0.7, 0.6 } } }, 1))
  end
  local n = 0
  for _, h in ipairs(sensors.hazards()) do
    local m = state[h.kind]
    if m and (h.x - eye[1]) ^ 2 + (h.z - eye[3]) ^ 2 < 60 * 60 then
      local at = mat4.multiply(mat4.translation(h.x, chain.ground(h.x, h.z), h.z), mat4.rotation_y(h.id))
      fk.gfx.draw(m, at, h.kind == "shard" and { emission = { 1.5 + math.sin(now * 3), 2, 2.5 }, emissive_colors = true } or { roughness = 0.8 })
      n = n + 1
    end
  end
  return n
end

return secrets

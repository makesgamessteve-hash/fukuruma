-- varied-terrain spec: local relief on every rocky world, the mix of landing sites, and the legged dolls' grade.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local universe = require("universe")
local planets = require("gen.planets")

local function step(n) for _ = 1, n or 1 do sim.step(game) end end

local function sandbox()
  game.story_start = nil
  sim.reset()
  actions.reset()
  game.init()
end

-- The rise and fall of the ground within metres of the point straight over (x, 1, z) (a 9 by 9 grid), and its height.
local function spread(surface, radius, x, z, metres)
  local lo, hi, a = 1e9, -1e9, metres / radius
  for i = -4, 4 do
    for j = -4, 4 do
      local dx, dz = x + i / 4 * a, z + j / 4 * a
      local l = math.sqrt(dx * dx + dz * dz + 1)
      local h = surface:height(dx / l, 1 / l, dz / l)
      lo, hi = math.min(lo, h), math.max(hi, h)
    end
  end
  local l = math.sqrt(x * x + z * z + 1)
  return hi - lo, surface:height(x / l, 1 / l, z / l)
end

return {
  ["every rocky world has hills, rugged land has more, the sea stays flat"] = function()
    for _, class in ipairs({ "terran", "desert", "ice", "barren" }) do
      local body = { class = class, radius = 6e6, seed = 4242, temperature = class == "ice" and 200 or 290 }
      local d = planets.describe(body)
      local land, hilly, most, sea, highest = 0, 0, 0, nil, -1e9
      for i = 0, 63 do
        local x, z = (i % 8) * 0.13 - 0.45, (i // 8) * 0.13 - 0.45
        local s, h = spread(d.surface, body.radius, x, z, 2000)
        highest = math.max(highest, h)
        if h > 50 then
          land = land + 1
          if s > 20 then hilly = hilly + 1 end
          most = math.max(most, s)
        elseif d.ocean and h < -200 then sea = math.max(sea or 0, s) end -- (dry worlds: basins, not seas)
      end
      assert(land >= 3 and hilly >= land * 0.6, class .. ": hills within 2 km on most land (" .. hilly .. " of " .. land .. ")")
      assert(most > 60, class .. ": somewhere rugged (" .. most .. " m)")
      assert(not sea or sea < 20, class .. ": the sea floor keeps its shape (" .. tostring(sea) .. ")")
      assert(highest <= d.relief, class .. ": the descriptor's relief bounds the ground")
    end
    local flat = planets.describe({ class = "terran", radius = 6e6, seed = 4242, temperature = 290 })
    planets.recipes.flatland = function() return { nodes = { height = { "const", value = 0.2 } }, relief = 1000, terrain = false } end
    local none = planets.describe({ class = "flatland", radius = 6e6, seed = 1, temperature = 290 })
    planets.recipes.flatland = nil
    assert(spread(none.surface, 6e6, 0, 0, 2000) < 1e-6 and flat.relief > 9000, "a recipe may opt out; others rise higher")
  end,
  ["landing sites are a mix: by the water, highlands, plains"] = function()
    local ok, err = pcall(function()
      sandbox()
      step()
      local sites, seen = universe.sites(), {}
      assert(#sites >= 1, "the home world has sites")
      for _, s in ipairs(sites) do
        assert(s.label == "coast" or s.label == "highlands" or s.label == "plains", "a known kind: " .. tostring(s.label))
        assert(not seen[s.label], "each kind once")
        seen[s.label] = true
      end
      local v = universe.view()
      for _, s in ipairs(v.sites) do
        if s.label == "coast" then assert(s.water, "the coast site has the sea in sight") end
      end
      if sites[1].label == "coast" then -- (the home world has a sea: the first site is by it, the sea to the north)
        assert(math.min(chain.ground(0, 1500), chain.ground(0, 3000)) < 0, "the sea lies north")
        for _, d in ipairs(chain.START) do
          if d[3] == 0 and d[4] < 0 then assert(chain.ground(d[2], d[4]) >= 0, d[1] .. " stands on land") end
        end
      end
      if seen.highlands and seen.plains then
        local hi, lo
        for _, s in ipairs(v.sites) do
          if s.label == "highlands" then hi = s.rise elseif s.label == "plains" then lo = s.rise end
        end
        assert(hi >= lo, "the highlands rise more than the plains")
      end
    end)
    sandbox()
    assert(ok, err)
  end,
  ["a legged doll stops at a slope too steep for it, and says so"] = function()
    local ground = chain.ground
    local ok, err = pcall(function()
      sandbox()
      step()
      local w
      for _, d in ipairs(chain.state().dolls) do if d.kind == "walker" then w = d end end
      local foot = w.z + 30
      chain.ground = function(_, z) return z > foot and (z - foot) * 2 or 0 end -- a wall of rock: twice as steep as high
      local events = 0
      sim.listen("too_steep", function(e) events = events + 1 assert(e.kind == "walker") end)
      sim.send("board", { id = w.id })
      sim.send("drive", { throttle = 1, turn = 0, lift = 0 })
      step(600)
      assert(w.z < foot and w.z > foot - 30 and w.speed == 0 and w.steep, "it walked up to the slope and stopped: " .. w.z)
      assert(events == 1, "said once: " .. events)
      sim.send("drive", { throttle = -1, turn = 0, lift = 0 })
      step(120)
      assert(w.z < foot - 5 and not w.steep, "it backs away freely")
    end)
    chain.ground = ground
    sandbox()
    assert(ok, err)
  end,
}

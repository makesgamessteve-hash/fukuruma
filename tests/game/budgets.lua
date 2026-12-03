-- The performance budgets (M14, docs/PERFORMANCE.md): the heaviest scenes, measured by what a frame asks of the GPU
-- (draws, triangles, lights, particles), so a change that blows the budget fails on every machine, fast or slow. The
-- device pass itself (frame times on phones, laptops and browsers) is done by hand with the F3 overlay.
local sim = require("fk.sim")

local BUDGET = { draws = 400, triangles = 6.0e5 } -- (the heaviest scenes sit near 120 draws and 110k triangles: room to grow, not to bloat)

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local interior = require("interior")
    fk.gfx.configure({ max_lights = 32, point_shadows = 4, shadow_cascades = 4, max_particles = 12000 }) -- (Ultra's load)
    local results = {}
    local function measure(name)
      t.frames(20) -- (streamed rooms and flora built)
      local draws, triangles = fk.gfx.stats()
      results[#results + 1] = string.format("%s: %d draws, %d triangles", name, draws, triangles)
      t.expect(draws <= BUDGET.draws and triangles <= BUDGET.triangles, "within budget: " .. results[#results])
    end
    measure("on foot at the range")
    local function find(kind)
      for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
    end
    local js = find("jump_ship")
    local jsi = require("dolls.jump_ship_interior")
    chain.state().at, chain.state().walk = js.id, { doll = js.id, x = 0, z = jsi.STOPS[7].z + 40 }
    measure("the Jump Ship's Bow concourse")
    chain.state().walk.x, chain.state().walk.z = 5000, jsi.STOPS[4].z
    measure("the Jump Ship's gallery among the stations")
    chain.state().walk.deck, chain.state().walk.x, chain.state().walk.z = jsi.CROWN, 0, jsi.CROWN_AT.z - 60
    measure("the Jump Ship's Crown")
    -- (crews spec: people drawn, the budget's 30 at most) a full mess at dinner, and a crowded keel car at a change of watch
    local crews, aboard = require("crews"), require("people.aboard")
    local function hour(h) -- (and no raid begun in the hours skipped)
      sim.tick = math.floor((h * 3600 - crews.START) / sim.dt)
      require("thieves").state().parties, require("thieves").state().raid_at = {}, sim.tick + 1e7
    end
    local ds = find("drop_ship")
    hour(16.5)
    local at = aboard.places("drop_ship").mess[1]
    for _, r in ipairs(interior.deck("drop_ship", at[1]).rooms) do
      if r.name == at[2] then chain.state().at, chain.state().walk = ds.id, { doll = ds.id, deck = at[1], x = r.door.x + r.side, z = r.door.z } end
    end
    t.frames(30) -- (the people's figures, a few a frame)
    measure("the Drop Ship's mess at dinner")
    hour(7.95)
    chain.state().at, chain.state().walk = js.id, { doll = js.id, x = 0, z = jsi.STOPS[7].z + 1 }
    sim.send("use", {})
    sim.step(game)
    sim.send("choose", { option = 1 }) -- (where to: the first stop offered)
    for _ = 1, 60 * 30 do sim.step(game) end
    t.expect(chain.state().walk.ride ~= nil, "riding the keel car")
    t.frames(30)
    measure("a crowded keel car")
    local ce = find("continental_explorer")
    chain.state().at, chain.state().walk = ce.id, { doll = ce.id, x = 0, z = 1 }
    for _, r in ipairs(interior.layout("continental_explorer").rooms) do
      if r.type == "biotope" then chain.state().walk.x, chain.state().walk.z = r.door.x + r.side * 2, r.door.z end
    end
    measure("the Continental Explorer's biotope")
    chain.state().walk = nil
    measure("at the Continental Explorer's controls")
    for _, line in ipairs(results) do print("budget " .. line) end
    print("budgets state hash " .. sim.hash())
  end,
}

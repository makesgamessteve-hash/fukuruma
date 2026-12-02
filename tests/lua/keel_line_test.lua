-- jump-ship-interior spec, phase 1 (add-keel-line): hulls are wound outwards, so one can be drawn from inside with its
-- back faces culled; hull-true interiors sit in their doll's own frame, and the doll's hull is drawn around them.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local hull = require("dolls.hull")
local chain = require("chain")
local interior = require("interior")

-- Six times the signed volume of a triangle mesh about point o: positive for a closed mesh wound outwards, the same
-- about every point.
local function volume(mesh, o)
  local P, I, v = mesh.positions, mesh.indices, 0
  for t = 1, #I, 3 do
    local a, b, c = (I[t] - 1) * 3, (I[t + 1] - 1) * 3, (I[t + 2] - 1) * 3
    local ax, ay, az = P[a + 1] - o[1], P[a + 2] - o[2], P[a + 3] - o[3]
    local bx, by, bz = P[b + 1] - o[1], P[b + 2] - o[2], P[b + 3] - o[3]
    local cx, cy, cz = P[c + 1] - o[1], P[c + 2] - o[2], P[c + 3] - o[3]
    v = v + ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
  end
  return v
end

return {
  ["every hull part is closed and wound outwards (lathes, tori and caps on every axis)"] = function()
    local checked = 0
    for _, def in ipairs(dolls.list) do
      for i, part in ipairs(def.hull) do
        local m = hull.build({ part }, 1, part.glow and "glow" or nil)
        local v0, v1 = volume(m, { 0, 0, 0 }), volume(m, { 3, -2, 5 })
        assert(v0 > 0, def.id .. " part " .. i .. " (" .. part[1] .. ") wound inwards: " .. v0)
        assert(math.abs(v0 - v1) <= 1e-6 * math.max(1, math.abs(v0)), def.id .. " part " .. i .. " (" .. part[1] .. ") is open")
        checked = checked + 1
      end
    end
    assert(checked > 150)
  end,
  ["a hull-true interior sits in its doll's frame, and the doll is drawn around it with back faces culled"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local own = { deck = function(n)
      return { free = { { x0 = -5, z0 = -5, x1 = 5, z1 = 5 } }, doors = {}, fixtures = {}, rooms = {}, spawn = { 0, 0 },
        seat = { 0, 4 }, length = 10, deck = n, kind = "test_hull", hull_true = true, level = n == 1 and 70 or 55 }
    end }
    dolls.register({ id = "test_hull", size_m = 1000, place = "orbit", interior = own,
      hull = { { "box", at = { 0, 0, 0 }, size = { 0.5, 0.2, 1 } } } })
    local d = { id = 999, kind = "test_hull", x = 100, y = 2000, z = -300, yaw = 0.5, hold = {} }
    local list = chain.state().dolls
    list[#list + 1] = d
    local f = chain.interior_frame(d, nil, 2)
    local p = chain.frame_point(f, 3, 1.65, -4)
    local m = chain.matrix(d, -0.05)
    local want = { m[1] * 3 + m[9] * -4 + m[13], 55 + 1.65 + m[14], m[3] * 3 + m[11] * -4 + m[15] }
    for k = 1, 3 do assert(math.abs(p[k] - want[k]) < 1e-6, "on the hull's own axes, at the deck's level: " .. k) end
    local draw, drawn = fk.gfx.draw, {}
    fk.gfx.draw = function(mesh, matrix, opts) drawn[#drawn + 1] = opts return draw(mesh, matrix, opts) end
    local function culled()
      drawn = {}
      chain.draw({}, { d.x, d.y + 70, d.z }, 0)
      local n = 0
      for _, o in ipairs(drawn) do if o.cull then n = n + 1 end end
      return n
    end
    assert(culled() == 0, "from outside: drawn as ever")
    chain.state().walk = { doll = d.id, x = 0, z = 0 }
    assert(culled() >= 2, "from inside: its hull, culled, in the planetary and the local slice")
    chain.state().walk = nil
    local at = chain.state().at
    dolls.by_id.test_hull.seat_within = true
    chain.state().at = d.id
    assert(culled() >= 2, "seated, a seat within the hull: culled as well")
    chain.state().at = at
    fk.gfx.draw = draw
    table.remove(list)
    table.remove(dolls.list)
    dolls.by_id.test_hull = nil
    assert(interior.layout("jump_ship").hull_true, "the Jump Ship's interior is hull-true")
  end,
  ["fix-jump-ship-scale: streamed rooms are built round their own centre, kilometres from the doll's origin"] = function()
    local jsi = require("dolls.jump_ship_interior")
    local l = interior.deck("jump_ship", jsi.KEEL)
    local bow = jsi.STOPS[#jsi.STOPS].z
    local near = interior.stream({}, l, 0, bow, function() return false end, function(t) return t end)
    assert(#near > 0)
    for _, e in ipairs(near) do
      local half = 0
      for _, r in ipairs(l.rooms) do
        if math.abs((r.x0 + r.x1) / 2 - e.offset[1]) < 1e-9 and math.abs((r.z0 + r.z1) / 2 - e.offset[3]) < 1e-9 then
          half = math.max(r.x1 - r.x0, r.z1 - r.z0)
        end
      end
      assert(half > 0, "each streamed room at its room's centre")
      for v = 1, #e.mesh.positions, 3 do
        assert(math.abs(e.mesh.positions[v]) <= half and math.abs(e.mesh.positions[v + 2]) <= half, "vertices round the centre")
      end
    end
  end,
}

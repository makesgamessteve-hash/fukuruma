-- jump-ship-interior spec (add-keel-line, phase 1): standing inside a doll with a hull-true interior, its hull is drawn
-- with its back faces culled: its own walls are not seen from within, what lies beyond them is (here the land and a
-- pillar of the same hull, whose outer faces still show).
return scenario {
  seed = 1,
  timeout_s = 120,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local dolls = require("dolls")
    t.frames(5)
    local own = { deck = function(n)
      return { free = { { x0 = -50, z0 = -50, x1 = 50, z1 = 50 } }, doors = {}, fixtures = {}, rooms = {}, spawn = { 0, 0 },
        seat = { 0, 4 }, length = 10, deck = n, kind = "test_hull", hull_true = true, level = 0 }
    end }
    dolls.register({ id = "test_hull", size_m = 1000, place = "ground", interior = own,
      hull = { { "box", at = { 0, 0, 0 }, size = { 0.5, 0.2, 1 }, color = { 0.8, 0.3, 0.3 } },
        { "box", at = { 0.05, 0, 0.1 }, size = { 0.02, 0.2, 0.02 }, color = { 0.2, 0.4, 0.9 } } } })
    local suit = chain.current()
    local d = { id = 999, kind = "test_hull", x = suit.x, y = suit.y, z = suit.z + 700, yaw = 0, hold = {} }
    local list = chain.state().dolls
    list[#list + 1] = d
    chain.state().walk = { doll = d.id, x = 0, z = 0 } -- shortcut: inside it
    game.helmet.yaw, game.helmet.pitch = 0.2, 0.15
    t.frames(6)
    t.expect(chain.walking().doll == d.id, "inside the hull")
    t.screenshot("hull_inside")
  end,
}

-- crews spec, bridges (add-crews phase 3): a station for every officer in every cockpit, inside the cabin and clear of
-- the seat; the Crown at the aft edge of the bow tower, 80 m across, with its observation balcony; the officers drawn at
-- their stations while on watch.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local cockpit = require("dolls.cockpit")
local crews = require("crews")
local interior = require("interior")
local jsi = require("dolls.jump_ship_interior")

return {
  ["every officer has a station on the bridge, inside the cabin and clear of the seat"] = function()
    for kind, list in pairs(crews.written) do
      local c = dolls.by_id[kind].cockpit
      local _, _, stations = cockpit.parts(c, kind)
      assert(#stations == #list, kind .. ": " .. #stations .. " stations for " .. #list .. " officers")
      local front = cockpit.anchors(c).front
      for k, st in ipairs(stations) do
        assert(math.abs(st[1]) < c.width / 2 and st[2] < front and st[2] > front - c.depth, kind .. " station " .. k .. " in the cabin")
        assert(math.abs(st[1]) > 1.8 or math.abs(st[2]) > 1.8, kind .. " station " .. k .. " clear of the seat")
        for j = 1, k - 1 do
          local o = stations[j]
          assert((st[1] - o[1]) ^ 2 + (st[2] - o[2]) ^ 2 > 1, kind .. ": stations " .. j .. " and " .. k .. " apart")
        end
      end
    end
    assert(#select(3, cockpit.parts(dolls.by_id.walker.cockpit)) == 0, "a cabin without its bridge (a mod's doll): no stations")
  end,
  ["the Crown: 80 m across at the tower's aft edge, the horseshoe round the seat, the balcony out over the back face"] = function()
    local L = 220000
    local t = interior.deck("jump_ship", jsi.CROWN)
    local hall, balcony
    for _, r in ipairs(t.rooms) do
      if r.round then hall = r elseif r.name == "observation balcony" then balcony = r end
    end
    assert(hall.round == 40 and math.abs((hall.z0 + hall.z1) / 2 - 0.4425 * L) < 1e-6, "at the tower top's aft edge")
    assert(hall.gap and hall.glints, "open aft, its panes glinting")
    assert(balcony.glass.floor and balcony.z1 > hall.z0 and balcony.z0 < hall.z0, "the balcony out beyond the hall")
    assert(interior.free(t, 0, (balcony.z0 + balcony.z1) / 2), "the balcony is walked onto")
    for _, f in ipairs(t.fixtures) do
      assert(interior.free(t, f[2], f[3]), f[1] .. " reached on foot")
    end
    local _, _, stations = cockpit.parts(dolls.by_id.jump_ship.cockpit, "jump_ship")
    for _, st in ipairs(stations) do
      local r = math.sqrt(st[1] * st[1] + st[2] * st[2])
      assert(math.abs(r - 9.5) < 1e-9 and st[2] < 4, "round the dais, open ahead")
    end
  end,
  ["the officers on watch are drawn at their stations"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local aboard = require("people.aboard")
    local d
    for _, o in ipairs(require("chain").state().dolls) do if o.kind == "space_station" then d = o end end
    local c = cockpit.build({}, dolls.by_id.space_station)
    local cache = {}
    assert(aboard.bridge(cache, d, c, { 0, 0, 0 }, 0, 1, { 0, 0, 0 }) == aboard.BUILDS, "a few new figures a frame")
    for _ = 1, 4 do aboard.frame(cache) aboard.bridge(cache, d, c, { 0, 0, 0 }, 0, 1, { 0, 0, 0 }) end
    local on = 0
    for _, w in ipairs(aboard.on_watch(d, crews.clock())) do if w then on = on + 1 end end
    assert(on >= 4 and on < 8, "two watches in three: " .. on)
    aboard.frame(cache)
    assert(aboard.bridge(cache, d, c, { 0, 0, 0 }, 0.3, 2, { 5, 0, 5 }) == on, "those on watch")
    assert(aboard.bridge(cache, nil, c, { 0, 0, 0 }, 0, 1, { 0, 0, 0 }) == 0 and aboard.bridge(cache, d, nil) == 0)
    local list, w = crews.officers(d), aboard.on_watch(d, crews.clock())
    for k, o in ipairs(list) do assert((cache[o.id] ~= nil) == w[k], "drawn only on watch") end
    local o = list[1]
    local p = aboard.person(cache, d, o)
    assert(p.dress.trim == require("people.look").TRIM.command, "the station chief in command's colour")
  end,
}

-- doll-nesting spec: each doll physically fits where it rides; the Jump Ship carries twenty folded stations, each
-- station one Drop Ship; the bays are drawn full and a deployed station unfolds.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local dolls = require("dolls")
local hull = require("dolls.hull")
local chain = require("chain")

-- The size of a mesh's bounding box along x, y and z.
local function extent(mesh)
  local lo, hi = { 1e18, 1e18, 1e18 }, { -1e18, -1e18, -1e18 }
  for i = 1, #mesh.positions, 3 do
    for k = 1, 3 do lo[k], hi[k] = math.min(lo[k], mesh.positions[i + k - 1]), math.max(hi[k], mesh.positions[i + k - 1]) end
  end
  return { hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3] }
end

return {
  ["every carried doll fits its bay, folded where it folds; the bays hold the count and do not overlap"] = function()
    assert(dolls.by_id.jump_ship.carries.space_station == 20 and dolls.by_id.space_station.carries.drop_ship == 1)
    local checked = 0
    for _, def in ipairs(dolls.list) do
      for kind, bay in pairs(def.bays or {}) do
        local inner = dolls.by_id[kind]
        assert(#bay.at >= (def.carries[kind] or 0), def.id .. ": a bay for each " .. kind)
        local e = extent(hull.stowed(inner, nil, bay.turn))
        for k = 1, 3 do
          assert(e[k] <= bay.size[k] * def.size_m, def.id .. ": " .. kind .. " fits along axis " .. k .. " (" .. e[k] .. ")")
        end
        for i = 1, #bay.at do
          for j = i + 1, #bay.at do
            local apart = false
            for k = 1, 3 do apart = apart or math.abs(bay.at[i][k] - bay.at[j][k]) >= bay.size[k] end
            assert(apart, def.id .. ": bays " .. i .. " and " .. j .. " apart")
          end
        end
        checked = checked + 1
      end
      for kind in pairs(def.carries or {}) do -- (without a bay: it still fits inside the hull's box)
        local outer, e = extent(hull.build(def.hull, def.size_m)), extent(hull.stowed(dolls.by_id[kind]))
        table.sort(outer) table.sort(e)
        for k = 1, 3 do assert(e[k] <= outer[k], def.id .. " holds a " .. kind) end
      end
    end
    assert(checked >= 3, "the station's drum and the Jump Ship's racks and hangar")
    local folded, open = extent(hull.stowed(dolls.by_id.space_station)), extent(hull.build(dolls.by_id.space_station.hull, 31000))
    assert(folded[1] < open[1] * 0.8 and folded[2] == open[2], "the rings fold in")
  end,
  ["the racks are drawn as full as the hold; a deployed station unfolds once it is out"] = function()
    sim.reset()
    actions.reset()
    game.init()
    sim.step(game)
    local js, station
    for _, d in ipairs(chain.state().dolls) do
      if d.kind == "jump_ship" then js = d elseif d.kind == "space_station" then station = d end
    end
    local state = {}
    js.hold.space_station = 19
    chain.draw(state, { 0, 2, 0 }, 0)
    assert(state.stowed["jump_ship/space_station"].count == 19, "one per occupied bay")
    js.hold.space_station = 30
    chain.draw(state, { 0, 2, 0 }, 0)
    assert(state.stowed["jump_ship/space_station"].count == 20, "no more than the bays")
    assert(chain.unfolded(state, station, 0) == 1, "out from the start: open")
    state.emerging[station.id] = { from = { js.x, js.y, js.z }, at = 10 }
    assert(chain.unfolded(state, station, 10 + chain.EMERGE) == dolls.by_id.space_station.folded, "folded while it eases out")
    local half = chain.unfolded(state, station, 10 + chain.EMERGE + chain.UNFOLD / 2)
    assert(half > 0.75 and half < 1 and chain.unfolded(state, station, 99) == 1, "then it opens")
    assert(chain.draw(state, { 0, 2, 0 }, 12) > 0)
    assert(chain.unfolded(state, js, 0) == 1, "a doll without folding parts")
    js.hold.space_station = 19
    sim.reset()
    game.init()
  end,
}

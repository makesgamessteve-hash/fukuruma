-- doll-models spec: every big doll seen from its survey drone, drawn from its model; the Jump Ship with its twenty
-- folded stations.
local chain = require("chain")
local dolls = require("dolls")

return scenario {
  seed = 1,
  timeout_s = 240,
  run = function(t)
    local game = require("game")
    t.frames(5)
    local suit, list = chain.current(), chain.state().dolls
    local function show(kind, name, more)
      local def = dolls.by_id[kind]
      local d = { id = 900, kind = kind, x = suit.x, y = suit.y + (def.place == "ground" and 0 or def.size_m), z = suit.z + def.size_m, yaw = 0, hold = {} }
      for k, v in pairs(more or {}) do d[k] = v end
      list[#list + 1] = d
      chain.state().at = d.id
      game.view, game.drone.yaw, game.drone.pitch = "drone", 0.6, 0.25
      t.frames(12)
      t.expect(chain.current().kind == kind, "at the " .. def.name)
      t.screenshot("doll_models_" .. (name or kind))
      list[#list] = nil
    end
    for _, kind in ipairs({ "land_explorer", "continental_explorer", "drop_ship", "space_station", "harbour" }) do show(kind) end
    show("jump_ship", nil, { hold = { space_station = 20 } })
  end,
}

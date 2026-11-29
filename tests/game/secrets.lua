-- secrets spec (M21): a Maker shard glowing in the grass, found on foot; F takes it and its lore is read.
return scenario {
  seed = 1,
  timeout_s = 200,
  run = function(t)
    local game = require("game")
    local chain = require("chain")
    local sensors = require("sensors")
    local dialogue = require("dialogue")
    fk.gfx.configure({ max_lights = 16, point_shadows = 2, shadow_cascades = 2 })
    t.frames(3)
    local shard
    for _, h in ipairs(sensors.hazards()) do if h.kind == "shard" then shard = h end end
    chain.move_suit(shard.x - 4, chain.ground(shard.x - 4, shard.z), shard.z)
    game.helmet.yaw, game.helmet.pitch = math.pi / 2, -0.45
    t.frames(40)
    t.screenshot("secret_shard")
    chain.move_suit(shard.x - 1, chain.ground(shard.x - 1, shard.z), shard.z)
    t.frames(2)
    t.expect(chain.use_hint() and chain.use_hint():find("SHARD", 1, true), "the hand: " .. tostring(chain.use_hint()))
    t.key("F", true) t.frames(1) t.key("F", false) t.frames(3)
    t.expect(dialogue.open() and dialogue.open().tree == "lore", "its lore is read")
    t.screenshot("secret_lore")
  end,
}

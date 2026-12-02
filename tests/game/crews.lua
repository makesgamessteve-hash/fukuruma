-- crews spec, rosters (add-crews phase 2): the crews' bonuses in play. With its driver the Land Explorer goes a tenth
-- faster than it would with nobody aboard; with the Jump Ship's helm officer a Drop Ship on autopilot catches the Jump
-- Ship faster; a second station deployed from the Jump Ship gets generated officers of its own, at half the bonus.
local sim = require("fk.sim")

return scenario {
  seed = 1,
  timeout_s = 60,
  run = function(t)
    local game, chain, crews, bonus = require("game"), require("chain"), require("crews"), require("bonus")
    t.frames(2)
    local function doll(kind)
      for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
    end
    local js, le = doll("jump_ship"), doll("land_explorer")
    t.expect(#crews.officers(js) == 12 and crews.officers(js)[2].name == "Rafael Inoue", "the Jump Ship's officers")
    local s, source = chain.state(), bonus.source
    -- the driver: how far the Land Explorer goes in two seconds at full throttle, with its crew and with none
    local function drive(with)
      local x, z = le.x, le.z
      s.at, le.speed, bonus.source = le.id, 0, with and source or nil
      le.drive = { throttle = 1, turn = 0, lift = 0 }
      for _ = 1, 120 do sim.step(game) end
      le.drive = { throttle = 0, turn = 0, lift = 0 }
      local dx, dz = le.x - x, le.z - z
      le.x, le.z, le.speed, bonus.source = x, z, 0, source
      return math.sqrt(dx * dx + dz * dz)
    end
    local fast, slow = drive(true), drive(false)
    t.expect(fast > slow * 1.05, string.format("the driver: %.2f m against %.2f m", fast, slow))
    t.expect(math.abs(bonus.factor("catch", js) - 1.1) < 1e-9, "the helm holds the Jump Ship steady for a catch")
    -- a second station: generated officers, half the bonus
    local second = chain.deploy_from(js, "space_station")
    t.frames(2)
    local list = crews.officers(second)
    t.expect(#list == 8 and not list[1].written and list[1].archetype, "the second station's officers")
    t.expect(math.abs(bonus.factor("wear", second) - 0.875) < 1e-9, "half a written officer's bonus")
    print("crews state hash " .. sim.hash())
  end,
}

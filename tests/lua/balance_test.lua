-- Balancing (docs/BALANCE.md): the game's rates checked against each other, so a change to one cannot quietly break
-- the loop of going out, coming back, eating, sleeping and keeping the dolls running.
local game = require("main")
local survival = require("survival")
local living = require("living")
local ecology = require("ecology")
local thieves = require("thieves")
local rivals = require("rivals")
local economy = require("economy")

return {
  ["going out and coming back"] = function()
    local reach = survival.OXYGEN * game.WALK / 2 -- metres out, walking, with air to come back
    assert(reach > 500, "a scan and back on one tank: " .. reach)
    assert(survival.FILTER < survival.OXYGEN, "toxic zones are for passing through, not staying in")
    assert(survival.POWER > survival.OXYGEN, "the suit's power outlasts its air")
  end,
  ["the needs come slower than the suit runs out"] = function()
    assert(living.HUNGER > survival.OXYGEN * 2, "several trips out between meals")
    assert(living.FATIGUE > living.HUNGER, "a meal before a sleep")
    assert(living.HARVEST * living.HUNGER > living.CROP * 4, "a biotope feeds the crew comfortably")
    assert(living.STORES * living.HUNGER > 3600 * 6, "a galley's stores last six hours")
  end,
  ["fighting is the last answer, but it works"] = function()
    local kill = 3 * ecology.SIDEARM.power
    assert(kill < 0.5 and kill > 0.3, "a kill costs a third to a half of the suit's power: fighting is the last answer")
    assert(survival.SHIELD.drain < survival.POWER / 5, "the shield is for emergencies")
    assert(ecology.STUN.cooldown < ecology.STUN.time + 1, "a stunned predator can be stunned again before it wakes for long")
  end,
  ["visitors come, but not all the time"] = function()
    assert(rivals.EVERY[1] >= 600, "rival ships at most every ten minutes")
    assert(thieves.RATE[5] <= 0.25 and thieves.ALONE >= 120, "a doll can be left alone for a while, even far out")
    assert(thieves.WARNING >= 55, "a minute to get back to a doll on the warning")
    assert(rivals.FIRST[1] >= 120, "nobody comes in the first two minutes")
    assert(thieves.PATIENCE >= 30, "sealing the doors is worth it")
  end,
  ["money"] = function()
    assert(require("story.tyrant").TRIBUTE <= 50, "the tribute can be paid from the start")
    for _, g in ipairs(economy.GOODS) do assert(g[2] < 100, g[1] .. ": affordable with the starting credits") end
  end,
  ["the dolls keep going"] = function()
    assert(living.WEAR / 2 > 1800, "half an hour of driving before worn engines slow a doll")
    assert(living.AIR > living.HUNGER, "life support needs less care than the crew")
  end,
}

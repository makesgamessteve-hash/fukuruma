-- crews spec, life aboard (add-crews phase 4): watches on the bridge; every doll's places for its crew; everyone where
-- their day puts them, a quarter hour at a time; only the budget drawn, the nearest first; riders in cars and lifts;
-- boarders send all but the officers to their cabins; heads turn to the Commander.
local game = require("main")
local sim = require("fk.sim")
local actions = require("fk.actions")
local chain = require("chain")
local crews = require("crews")
local interior = require("interior")
local aboard = require("people.aboard")

local function start()
  sim.reset()
  actions.reset()
  game.init()
  sim.step(game)
end

local function doll(kind)
  for _, d in ipairs(chain.state().dolls) do if d.kind == kind then return d end end
end

local function built(cache, d, t, alarm)
  for _ = 1, 20 do if aboard.update(cache, d, t, alarm) then return end end
  error("the index did not finish")
end

return {
  ["the ship's clock starts at 08:00 and runs with the simulation"] = function()
    start()
    assert(math.abs(crews.clock() - (8 * 3600 + sim.dt)) < 1e-9)
  end,
  ["officers stand two watches in three: about two thirds of each bridge on duty at any hour"] = function()
    start()
    local d = doll("jump_ship")
    for h = 0, 23 do
      local on = 0
      for _, w in ipairs(aboard.on_watch(d, h * 3600 + 1800)) do if w then on = on + 1 end end
      assert(on >= 6 and on <= 10, h .. "h: " .. on)
    end
  end,
  ["every crewed doll has its places: cabins, a place to eat, every pastime, the families' schools and workplaces"] = function()
    for kind in pairs(crews.SIZE) do
      local pl = aboard.places(kind)
      assert(pl.quarters and (pl.mess or pl.galley), kind .. ": cabins and a place to eat")
      for _, t in ipairs(crews.PASTIMES[kind]) do assert(pl[t], kind .. " has a " .. t) end
      if crews.PARTNERS[kind] then
        for _, j in ipairs(crews.CIVIL) do assert(pl[j[2]], kind .. " has a " .. j[2]) end
        assert(pl.school and pl.playground, kind .. ": a school and a playground")
      end
      for _, list in pairs(kind ~= "walker" and crews.JOBS or {}) do -- (the Walker's six make do)
        for _, j in ipairs(list) do assert(j[2] == "bridge" or pl[j[2]] or j[2] == "hangar" or j[2] == "biotope", kind .. ": " .. j[2]) end
      end
    end
    assert(#aboard.places("jump_ship").mess == 21, "a mess in each of the Jump Ship's 21 districts")
    assert(#aboard.places("space_station").mess == 3 and #aboard.places("space_station").bar == 2)
    local tm = interior.deck("space_station", 2)
    for _, r in ipairs(tm.rooms) do if r.type == "pool" then assert(r.x1 - r.x0 == 20 and r.height == 6) end end
  end,
  ["every place has its spots, each one inside the room"] = function()
    for _, kind in ipairs({ "space_station", "jump_ship" }) do
      for t, list in pairs(aboard.places(kind)) do
        local at = list[1]
        local layout = interior.deck(kind, at[1])
        for _, r in ipairs(layout.rooms) do
          if r.name == at[2] then
            local spots = aboard.spots(layout, r)
            assert(#spots > 0 or t == "lift", kind .. " " .. t .. " has spots")
            local w, dp = r.x1 - r.x0, r.z1 - r.z0
            for _, s in ipairs(spots) do assert(math.abs(s[1]) < w / 2 and math.abs(s[2]) < dp / 2, kind .. " " .. t .. ": a spot in the room") end
          end
        end
      end
    end
  end,
  ["dinner: the Drop Ship's mess has crew at its tables at the evening meal"] = function()
    start()
    local d, cache = doll("drop_ship"), {}
    local seated = 0
    for h = 16, 21 do
      local c = {}
      built(c, d, h * 3600 + 1800)
      local at = aboard.places("drop_ship").mess[1]
      seated = math.max(seated, #(c.index[crews.state().of[d.id]].rooms[at[1] .. "/" .. at[2]] or {}))
    end
    assert(seated >= 4, "at the tables: " .. seated)
    built(cache, d, 18 * 3600)
  end,
  ["a school morning on the Jump Ship: children in a school, no more drawn than the budget"] = function()
    start()
    local d, cache = doll("jump_ship"), {}
    built(cache, d, 10 * 3600)
    local at = aboard.places("jump_ship").school[1]
    local layout = interior.deck("jump_ship", at[1])
    local room
    for _, r in ipairs(layout.rooms) do if r.name == at[2] then room = r end end
    local list = cache.index[crews.state().of[d.id]].rooms[at[1] .. "/" .. at[2]]
    assert(#list > 30, "a whole school: " .. #list)
    local pupils = 0
    for _, i in ipairs(list) do if crews.person(crews.state().of[d.id], i).child then pupils = pupils + 1 end end
    assert(pupils > #list / 2, "pupils and their teachers: " .. pupils .. " of " .. #list)
    local met = aboard.people(cache, d, layout, room.door.x, room.door.z)
    assert(#met > 0 and #met <= aboard.BUDGET, "drawn: " .. #met)
    aboard.frame(cache)
    local frame = { x = 0, y = 0, z = 0, yaw = 0 }
    local n = aboard.draw(cache, d, layout, room.door.x, room.door.z, frame, 1, { room.door.x, 1.65, room.door.z })
    assert(n == aboard.BUILDS, "a few new figures a frame: " .. n)
  end,
  ["the walk of the whole Jump Ship at several hours never meets more than the budget"] = function()
    start()
    local d = doll("jump_ship")
    for _, h in ipairs({ 3, 8, 12, 19 }) do
      local cache = {}
      built(cache, d, h * 3600)
      for n = 1, 24 do
        local layout = interior.deck("jump_ship", n)
        for _, r in ipairs(layout.rooms) do
          if r.name ~= "corridor" and not r.docked and r.x1 - r.x0 < 200 then
            assert(#aboard.people(cache, d, layout, (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2) <= aboard.BUDGET)
          end
        end
      end
    end
  end,
  ["the same people at the same hour a day later"] = function()
    start()
    local d, a, b = doll("continental_explorer"), {}, {}
    built(a, d, 13 * 3600)
    built(b, d, 37 * 3600)
    local ka = a.index[crews.state().of[d.id]]
    local kb = b.index[crews.state().of[d.id]]
    for room, list in pairs(ka.rooms) do
      for k, i in ipairs(list) do
        local p = crews.person(crews.state().of[d.id], i)
        if not p.officer and crews.where(p, 13 * 3600 + 450).place ~= "pastime" then assert(kb.rooms[room] and kb.rooms[room][k], room) end
      end
    end
  end,
  ["on their way: people walk the corridor to their rooms, and ride the cars and lifts"] = function()
    start()
    local d, cache = doll("space_station"), {}
    built(cache, d, 8 * 3600 + 60) -- (the watch changes at 08:00)
    local idx = cache.index[crews.state().of[d.id]]
    assert(#idx.riders > 20, "on the move: " .. #idx.riders)
    assert(#aboard.riders(cache, d, 5) == 5 and #aboard.riders({}, d, 5) == 0)
    local deck, list = next(idx.moving)
    local layout = interior.deck("space_station", deck)
    local walkers = 0
    for z = 0, layout.length, 20 do
      for _, s in ipairs(aboard.people(cache, d, layout, 0, z)) do if s[5] == "walk" then walkers = walkers + 1 end end
    end
    assert(#list > 0 and walkers > 0, "walking the corridor")
    aboard.frame(cache)
    assert(aboard.draw_riders(cache, d, { 0, 1.65, 0 }, 0, aboard.CAR, 1, { 0, 1.65, 0 }) == aboard.BUILDS)
  end,
  ["boarders aboard: everyone but the officers in their cabins"] = function()
    start()
    local d, cache = doll("land_explorer"), {}
    built(cache, d, 15 * 3600, true)
    local idx = cache.index[crews.state().of[d.id]]
    assert(next(idx.moving) == nil and #idx.riders == 0, "nobody about")
    local n = 0
    for room, list in pairs(idx.rooms) do
      local deck, name = room:match("^(%d+)/(.*)$")
      for _, r in ipairs(interior.deck("land_explorer", tonumber(deck)).rooms) do
        if r.name == name then assert(r.type == "quarters", room) end
      end
      for _, i in ipairs(list) do assert(not crews.person(crews.state().of[d.id], i).officer) n = n + 1 end
    end
    assert(n == crews.count("land_explorer") - 3, "the whole crew but its officers: " .. n)
    assert(aboard.update(cache, d, 15 * 3600 + 1, true), "the same quarter hour: ready")
    assert(not aboard.update(cache, nil, 0) and not aboard.update({}, { id = -1, kind = "exosuit" }, 0))
  end,
  ["a mess at dinner drawn round the Commander, heads turning; the figures unseen longest let go"] = function()
    start()
    local d, cache = doll("drop_ship"), {}
    built(cache, d, 18 * 3600 + 450)
    local at = aboard.places("drop_ship").mess[1]
    local layout = interior.deck("drop_ship", at[1])
    for _, r in ipairs(layout.rooms) do
      if r.name == at[2] then
        local x, z = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
        for _ = 1, 30 do aboard.frame(cache) aboard.draw(cache, d, layout, x, z, { x = 0, y = 0, z = 0, yaw = 0 }, 1, { x, 1.65, z }) end
        local n = 0
        for _ = 1, 3 do aboard.frame(cache) n = aboard.draw(cache, d, layout, x, z, { x = 0, y = 0, z = 0, yaw = 0 }, 1, { x, 1.65, z }) end
        assert(n >= 4, "the mess at dinner: " .. n)
        game.officer_view = cache -- a landing: they look out, the nearest says a line
        sim.emit("arrived", { position = { 0, 0, 0 }, kind = "drop_ship", id = d.id, strength = 0.5 })
        sim.step(game)
        assert(game.toast and game.toast.text:find(": AND WE'RE THERE"), game.toast and game.toast.text)
        aboard.frame(cache)
        assert(aboard.draw(cache, d, layout, x, z, { x = 0, y = 0, z = 0, yaw = 0 }, 2, { x, 1.65, z }) >= 4)
        game.officer_view = nil
        for _ = 1, 3 do aboard.frame(cache) end
        assert(aboard.react(cache, 3) == nil, "nobody met lately: no line")
      end
    end
    aboard.KEEP, aboard.BUILDS = 2, 30
    aboard.frame(cache)
    aboard.frame(cache)
    local figs = 0
    for _, e in pairs(cache) do if type(e) == "table" and e.fig then figs = figs + 1 end end
    aboard.KEEP, aboard.BUILDS = 120, 2
    assert(figs == 2, "the longest unseen let go: " .. figs)
  end,
}

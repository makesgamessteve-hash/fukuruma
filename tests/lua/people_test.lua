-- crews spec, people (add-crews phase 1): looks from seeds, the figure's morphs and parts, procedural poses and
-- portraits; the same person every time, a face of their own for every seed.
local look = require("people.look")
local figure = require("people.figure")
local pose = require("people.pose")

local function fails(fn, ...)
  local ok, err = pcall(fn, ...)
  assert(not ok, "expected an error")
  return tostring(err)
end

local function same(a, b)
  if type(a) ~= "table" then return a == b end
  for k, v in pairs(a) do if not same(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

return {
  ["a look is the same for the same seed and options, and different for another seed"] = function()
    assert(same(look.describe(7), look.describe(7)))
    assert(not same(look.describe(7), look.describe(8)))
    local fixed = look.describe(9, { sex = "f", age = 30, hair = "bob", ancestry = { asian = 1 }, beard = false, glasses = true })
    assert(fixed.sex == "f" and fixed.age == 30 and fixed.hair == "bob" and fixed.ancestry.asian == 1 and fixed.glasses)
    assert(not fixed.beard and fixed.height == look.ADULT, "every adult the Commander's height")
    local child = look.describe(10, { age = 9 })
    assert(child.height < look.ADULT * 0.8 and not child.beard, "children are smaller, and beardless")
    local hairs, sexes = {}, {}
    for seed = 1, 200 do
      local l = look.describe(seed)
      hairs[l.hair], sexes[l.sex] = true, true
      assert(l.age >= 22 and l.age <= 64 and l.height == look.ADULT)
      for _, c in ipairs({ l.skin, l.hair_color, l.brow_color, l.iris }) do
        for i = 1, 3 do assert(c[i] >= 0 and c[i] <= 1) end
      end
      if l.sex == "f" then assert(not l.beard, "no beards on women") end
    end
    for _, h in ipairs(look.HAIR) do assert(hairs[h], "every hair style turns up: " .. h) end
    assert(sexes.f and sexes.m)
    local given = look.describe(11, { skin = { 0.5, 0.4, 0.3 }, iris = { 0.1, 0.2, 0.3 }, hair_color = { 0.2, 0.2, 0.2 }, brow_color = { 0.1, 0.1, 0.1 }, headset = true })
    assert(given.skin[1] == 0.5 and given.iris[3] == 0.3 and given.headset)
  end,
  ["uniforms: the doll's working colours with the department's trim; children in their own clothes"] = function()
    local eng, med = look.uniform("eng", 2), look.uniform("med", 2)
    assert(eng.cloth == med.cloth and eng.trim ~= med.trim)
    assert(eng.sleeves == "rolled" and med.sleeves == "long", "sleeves rolled for physical work")
    assert(look.uniform("nobody").trim == look.TRIM.ops)
    assert(look.uniform("ops", 5).cloth == look.uniform("ops", 1).cloth, "liveries wrap round")
    local kid = look.uniform("ops", 1, { child = true, seed = 4 })
    assert(kid.collar == false and same(kid, look.uniform("ops", 1, { child = true, seed = 4 })))
    assert(look.uniform(nil, nil, { child = true }).cloth)
  end,
  ["morph weights: the macros sum to one, the face is the look's own"] = function()
    for _, age in ipairs({ 9, 18, 30, 80 }) do
      local w = figure.weights(look.describe(3, { age = age, sex = "m", ancestry = { african = 0.7, asian = 0.3 } }))
      local eth, uni = 0, 0
      for name, x in pairs(w) do
        if name:match("^universal") then uni = uni + x elseif not name:find("/") then eth = eth + x end
      end
      assert(math.abs(eth - 1) < 1e-9 and math.abs(uni - 1) < 1e-9, "age " .. age)
    end
    local names = {}
    for _, n in ipairs(figure.human():targets()) do names[n] = true end
    for name in pairs(figure.weights(look.describe(5))) do assert(names[name], "a target of the figure: " .. name) end
    assert(same(figure.weights(look.describe(5)), figure.weights(look.describe(5))))
    assert(not same(figure.weights(look.describe(5)), figure.weights(look.describe(6))))
  end,
  ["figures: cached per look, a level of detail by distance, everyone 1.77 m"] = function()
    local l = look.describe(21, { hair = "bun", glasses = true, headset = true, beard = false })
    local dress = look.uniform("flight", 1)
    local fig = figure.get(l, dress)
    assert(figure.get(l, dress) == fig, "cached")
    assert(figure.get(l, look.uniform("med", 1)) ~= fig, "a new dress, a new figure")
    fig = figure.get(l, dress)
    assert(fig.extra and fig.extra_table, "bun, glasses, headset and collar")
    assert(figure.lod(1) == 1 and figure.lod(8) == 2 and figure.lod(30) == 3)
    for lod = 1, 3 do
      local m = figure.meshes(fig, lod)
      assert(m.body and m.clothes and figure.meshes(fig, lod) == m)
    end
    local top = 0
    for i = 2, #fig.rig.rest do top = math.max(top, fig.rig.rest[i][2]) end
    assert(top > 1.4 and top < 1.77, "the head joint below the crown: " .. top)
    local plain = figure.get(look.describe(22, { hair = "bald", glasses = false, beard = true, headset = false }), look.uniform("ops", 1, { child = true }))
    assert(plain.extra == nil, "nothing extra: no collar on children's clothes")
    figure.draw(fig, require("mat4").identity(), { kind = "walk", t = 1 }, 2)
    figure.draw(plain, require("mat4").identity(), nil, nil, { slice = "local" })
  end,
  ["poses: the rest pose stays, every pose moves the bones it should"] = function()
    local fig = figure.get(look.describe(31), look.uniform("ops", 1))
    local rig = fig.rig
    local function bone(m, name)
      local o = (rig.index[name] - 1) * 16
      return { table.unpack(m, o + 1, o + 16) }
    end
    local function moved(a, b, name)
      local x, y = bone(a, name), bone(b, name)
      for i = 1, 16 do if math.abs(x[i] - y[i]) > 1e-6 then return true end end
      return false
    end
    local stand = pose.bones(rig, { kind = "stand", t = 0 })
    assert(#stand == 17 * 16)
    local p = bone(stand, "pelvis")
    assert(math.abs(p[1] - 1) < 1e-9 and math.abs(p[16] - 1) < 1e-9, "the pelvis upright at rest")
    -- the arms hang down: the hand's head moves towards the body's middle
    local hand = rig.rest[rig.index["hand.l"]]
    local h = bone(stand, "hand.l")
    local x = h[1] * hand[1] + h[5] * hand[2] + h[9] * hand[3] + h[13]
    assert(x < hand[1] - 0.1, "the left hand comes down to the side: " .. x .. " from " .. hand[1])
    local walk = pose.bones(rig, { kind = "walk", phase = 1 })
    assert(moved(stand, walk, "upperleg.l") and moved(stand, walk, "upperarm.r"))
    local sit = pose.bones(rig, { kind = "sit", seat = 0.45 })
    assert(bone(sit, "pelvis")[14] < -0.3, "sitting lowers the hips")
    local typing = pose.bones(rig, { kind = "type", t = 1 })
    assert(moved(sit, typing, "lowerarm.l") and moved(sit, typing, "hand.r"))
    local talk = pose.bones(rig, { kind = "talk", t = 1 })
    assert(moved(stand, talk, "lowerarm.r"))
    local looking = pose.bones(rig, { kind = "stand", t = 0, look = { 5, -5 } })
    assert(moved(stand, looking, "head") and moved(stand, looking, "neck"))
    assert(#pose.bones(rig, {}) == 17 * 16)
  end,
  ["portraits: 48 x 48, at most 32 colours, the same every time, drawn as runs"] = function()
    local l = look.describe(41, { glasses = true, headset = true })
    local fig = figure.get(l, look.uniform("science", 3))
    local p = figure.portrait(fig)
    assert(p.size == 48 and #p.pixels == 48 * 48 * 3 and figure.portrait(fig) == p)
    local colours, n = {}, 0
    for i = 1, #p.pixels, 3 do
      local key = p.pixels:sub(i, i + 2)
      if not colours[key] then colours[key], n = true, n + 1 end
    end
    assert(n <= 32 and n > 8, "colours: " .. n)
    for _, runs in ipairs(p.rows) do
      local w = 0
      for _, r in ipairs(runs) do w = w + r[2] end
      assert(w == 48)
    end
    local again = figure.get(look.describe(41, { glasses = true, headset = true }), look.uniform("science", 3))
    assert(figure.portrait(again).pixels == p.pixels, "the same person, the same portrait")
    figure.draw_portrait(p, 10, 10)
  end,
  ["fk.human refuses what it cannot use"] = function()
    local h = figure.human()
    assert(fk.human.load("people/human.bin") == h, "cached by path")
    assert(fails(fk.human.load, "people/none.bin"):find("cannot find"))
    assert(fails(fk.human.load, "people/CREDITS.md"):find("not a human figure"))
    assert(#h:parts() >= 10 and #h:bones() == 17 and h:bones()[1].parent == 0 and h:bones()[2].parent == 1)
    assert(fails(h.shape, h, { nosuch = 1 }):find("no target"))
    assert(fails(h.shape, h, { [1] = 1 }):find("no target"))
    assert(fails(h.shape, h, { ["nose/nose-hump-incr"] = 9 }):find("from %-4 to 4"))
    assert(fails(h.shape, h, {}, 5):find("height"))
    local s = h:shape({}, 1.77)
    assert(#s:joints() == 17 * 3)
    local skin = { "skin", { colors = { { 1, 1, 1 } } } }
    assert(fails(s.mesh, s, 1, { { "tail", { colors = { { 1, 1, 1 } } } } }):find("no part"))
    assert(fails(s.mesh, s, 9, { skin }):find("levels of detail"))
    assert(fails(s.mesh, s, 1, {}):find("1 to 16 parts"))
    assert(fails(s.mesh, s, 1, { 5 }):find("{part, paint}"))
    assert(fails(s.mesh, s, 1, { { "skin", { colors = {} } } }):find("1 to 8"))
    assert(fails(s.mesh, s, 1, { { "skin", {} } }):find("'colors'"))
    assert(fails(s.mesh, s, 1, { { "skin", { colors = { 5 } } } }):find("colour 1"))
    assert(fails(s.mesh, s, 1, { { "skin", { colors = { { 1, 1, 1 } }, offset = 0 / 0 } } }):find("finite"))
    assert(s:mesh(3, { skin }))
    local function portrait(view) return s:portrait({ skin }, view) end
    assert(#portrait({ size = 8, colors = 0 }) == 8 * 8 * 3)
    assert(fails(portrait, { size = 2 }):find("size"))
    assert(fails(portrait, { colors = 999 }):find("colors"))
    assert(fails(portrait, { fov = 5 }):find("fov"))
    assert(fails(portrait, { key = { 0, 0, 0 } }):find("must not be zero"))
    assert(fails(portrait, { bones = { 1, 2 } }):find("16 numbers"))
    assert(fails(portrait, { eye = 5 }))
    local extra = { positions = { 0, 1.6, 0.2, 0.1, 1.6, 0.2, 0, 1.7, 0.2 }, colors = { 1, 0, 0, 1, 0, 0, 1, 0, 0 }, indices = { 1, 2, 3 }, joints = { 5, 5, 5 } }
    assert(#portrait({ size = 8, extra = extra }) == 8 * 8 * 3)
    extra.joints = { 5, 5, 99 }
    assert(fails(portrait, { extra = extra }):find("joints"))
    extra.joints, extra.indices = { 5, 5, 5 }, { 1, 2, 7 }
    assert(fails(portrait, { extra = extra }):find("indices"))
    extra.indices = { 1, 2 }
    assert(fails(portrait, { extra = extra }):find("whole triangles"))
  end,
}

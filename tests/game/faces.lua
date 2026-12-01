-- crews spec, people: the Jump Ship's twelve officers lined up at the Commander's height in their working uniforms
-- (standing, walking, talking, sitting at a console), a close look at three faces, and their 48 x 48 portraits.
-- Every figure and portrait is the same for the same look on every run.
local function officers(look)
  local A, F, M = { african = 1 }, "f", "m"
  local list = {
    { "command", { sex = F, age = 52, ancestry = { caucasian = 0.5, asian = 0.5 }, hair = "bun" } },
    { "flight", { sex = M, age = 31, ancestry = { asian = 0.6, caucasian = 0.4 }, hair = "short", headset = true, beard = false } },
    { "science", { sex = M, age = 47, ancestry = A, hair = "crop", beard = true } },
    { "eng", { sex = M, age = 38, ancestry = { caucasian = 1 }, hair = "short", beard = false } },
    { "science", { sex = F, age = 29, ancestry = { caucasian = 0.85, asian = 0.15 }, hair = "bob" } },
    { "ops", { sex = M, age = 35, ancestry = { caucasian = 0.7, african = 0.15, asian = 0.15 }, hair = "short", headset = true, beard = true } },
    { "ops", { sex = F, age = 41, ancestry = { caucasian = 1 }, hair = "bun", hair_color = { 0.45, 0.18, 0.08 } } },
    { "eng", { sex = F, age = 44, ancestry = { african = 0.9, caucasian = 0.1 }, hair = "crop" } },
    { "ops", { sex = M, age = 61, ancestry = { caucasian = 1 }, hair = "bald", beard = true } },
    { "flight", { sex = F, age = 33, ancestry = { asian = 0.6, caucasian = 0.4 }, hair = "short", headset = true } },
    { "med", { sex = M, age = 55, ancestry = { caucasian = 1 }, hair = "crop", glasses = true, beard = false } },
    { "ops", { sex = F, age = 58, ancestry = { caucasian = 1 }, hair = "bob", glasses = true } },
  }
  local out = {}
  for i, o in ipairs(list) do out[i] = { look = look.describe(100 + i, o[2]), dress = look.uniform(o[1], 1) } end
  return out
end

return scenario {
  seed = 1,
  timeout_s = 120,
  run = function(t)
    local game, mat4, shapes = require("game"), require("mat4"), require("shapes")
    local look, figure = require("people.look"), require("people.figure")
    fk.gfx.configure({ width = 480, height = 270, fill = false, supersample = 1, taa = false, shadow_cascades = 2,
      shadow_size = 1024, ao_samples = 8, max_lights = 8, hdr = true, bloom = true, dither = true })
    fk.gfx.palette(nil)
    local crew = officers(look)
    for _, c in ipairs(crew) do c.fig = figure.get(c.look, c.dress) end
    t.expect(figure.get(crew[1].look, crew[1].dress) == crew[1].fig, "a look's figure is cached")
    -- everyone the Commander's height; the same face for the same seed, different faces for different seeds
    local again = figure.get(look.describe(101, { sex = "f", age = 52, ancestry = { caucasian = 0.5, asian = 0.5 }, hair = "bun" }), crew[1].dress)
    t.expect(figure.portrait(again).pixels == figure.portrait(crew[1].fig).pixels, "the same look, the same portrait")
    for i = 2, #crew do
      t.expect(figure.portrait(crew[i].fig).pixels ~= figure.portrait(crew[1].fig).pixels, "a face of their own: " .. i)
    end
    local ground = fk.gfx.mesh(shapes.plane(60, { 0.42, 0.40, 0.37 }, 4))
    local desk = fk.gfx.mesh(shapes.box(1.0, 0.75, 0.6, { 0.25, 0.27, 0.3 }))
    local POSES = { "stand", "walk", "talk", "stand", "talk", "walk", "stand", "type", "stand", "walk", "talk", "stand" }
    local view, close, portraits
    game.draw = function()
      local time = 2.0
      fk.gfx.camera(view, mat4.perspective(math.rad(close and 22 or 40), 480 / 270, 0.05, 200))
      fk.gfx.clear(0.2, 0.17, 0.13)
      fk.gfx.sun({ direction = { 0.4, 0.8, 0.6 }, color = { 1, 0.86, 0.7 }, intensity = 4 })
      fk.gfx.ambient({ sky = { 0.5, 0.45, 0.4 }, ground = { 0.3, 0.25, 0.2 }, intensity = 0.7 })
      fk.gfx.light({ position = { -2, 2.6, 3 }, color = { 0.6, 0.75, 1 }, intensity = 6, radius = 12 })
      fk.gfx.draw(ground, mat4.identity(), { roughness = 0.9 })
      for i, c in ipairs(crew) do
        local x = (i - 6.5) * 0.85
        local kind = POSES[i]
        local place = mat4.translation(x, 0, kind == "type" and -0.3 or 0)
        if kind == "type" then fk.gfx.draw(desk, mat4.translation(x, 0.375, 0.35), { roughness = 0.6 }) end
        local dist = close and 2 or 8
        figure.draw(c.fig, place, { kind = kind, t = time + i, phase = i * 0.8, look = { (i % 3 - 1) * 0.4, 0 } }, dist)
      end
      if portraits then -- the portraits on the HUD
        fk.gfx.rect(0, 0, 480, 270, { 0.08, 0.08, 0.09, 1 })
        for i, c in ipairs(crew) do
          local col, row = (i - 1) % 6, (i - 1) // 6
          figure.draw_portrait(figure.portrait(c.fig), 24 + col * 74, 40 + row * 100)
          fk.gfx.rect(24 + col * 74, 40 + row * 100 + 48, 48, 2, { c.dress.trim[1], c.dress.trim[2], c.dress.trim[3], 1 })
        end
      end
    end
    view = mat4.look_at({ 0, 1.3, 8.5 }, { 0, 1.0, 0 })
    t.frames(30)
    t.screenshot("faces_lineup")
    close = true
    view = mat4.look_at({ -0.85, 1.62, 2.2 }, { -0.85, 1.58, 0 })
    t.frames(30)
    t.screenshot("faces_close")
    portraits = true
    t.frames(5)
    t.screenshot("faces_portraits")
  end,
}

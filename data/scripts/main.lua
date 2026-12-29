-- The sandbox, seen through the Commander's eyes from inside the Exosuit (3.6 m), on a lit test range with
-- wind, music and sound effects. Look with the mouse, the right stick or by dragging on the right half of a
-- touch screen; walk with WASD, the arrow keys, the left stick or the touch stick, towards where you look;
-- sprint with Shift, A or RUN; scan with E, X or SCAN. V, the gamepad's Back button or VIEW opens the survey
-- drone's outside view, which is for looking only. Escape, Start or MENU opens the settings; F5 saves, F9 loads.
-- The suit is a physics character: it climbs low steps, stops at walls and the beacon tower, and pushes the crates.
-- The range stands on a world of a generated star system; M, Y or MAP opens the galaxy and system maps, from which the
-- Jump Ship jumps the range to another star (the sky, the light and gravity follow).
-- Simulation (sim.*) uses only arithmetic and sqrt, so it is the same on every platform; animation, camera
-- and effects are presentation.
local mods = require("mods")
mods.load() -- (first: the mods' files overlay data/ for every module after)
local mat4 = require("mat4")
local jump_ship = require("jump_ship")
local sim = require("fk.sim")
local actions = require("fk.actions")
local anim = require("fk.anim")
local spring = require("fk.spring")
local camera = require("fk.camera")
local feel = require("fk.feel")
local touch_view = require("touch_view")
local shapes = require("shapes")
local graphics = require("settings.graphics")
local comfort = require("settings.comfort")
local audio = require("settings.audio")
local music = require("fk.music")
local reverb = require("fk.reverb")
local menu = require("menu")
local feedback = require("feedback")
local save = require("fk.save")
local tween = require("fk.tween")
local hud = require("hud")
local UI = require("fk.ui").COLORS -- (one look for every screen: visual-style spec)
local frames = require("fk.frames")
local universe = require("universe")
local transit = require("transit")
local navmap = require("navmap")
local terrain = require("terrain")
local scatter = require("scatter")
local dig = require("dig")
local chain = require("chain")
local warp = require("warp")
local panels = require("panels")
local help = require("help")
local cockpit = require("dolls.cockpit")
local interior = require("interior")
local sensors = require("sensors")
local survival = require("survival")
local environment = require("environment")
local ecology = require("ecology")
local fire = require("fire")
local factions = require("factions")
local settlements = require("settlements")
local artifacts = require("artifacts")
local thieves = require("thieves")
local dialogue = require("dialogue")
local economy = require("economy")
local research = require("research")
local living = require("living")
local rivals = require("rivals")
local archetypes = require("archetypes")
local net = require("net")
local story = require("story")
local title = require("title")
local contracts = require("contracts")
mods.run() -- the mods register their content with the modules above
local hull = require("dolls.hull")
local dolls = require("dolls")
local S = require("strings").t -- (text from the string tables)
local ship_ai = require("ship_ai")
local weather = require("weather")

local game = {}

game.WALK, game.RUN = 2.6, 6.3 -- m/s, matched to the clips' strides
local ACCEL = 9                -- m/s^2 towards the wanted velocity
local GROUND_SIZE = 160
local SCAN_COOLDOWN = 120      -- ticks between scans
local EYE = { 0, 0.26, 0.22 }  -- the eyes behind the visor, from the head joint
local SUIT_RADIUS, SUIT_HEIGHT = 0.8, 3.6
local CRATES = { { -6, 5 }, { -4.6, 7.2 }, { 9, -4 } }
local CRATE_SIZE, CRATE_MASS = 1.6, 400 -- kg: the suit can push them

function game.init()
  -- A game started by a player (fk.story: the engine's word, and a seed for a new universe) opens on the title screen,
  -- with the field behind it; scenarios, tests and --sandbox start on the range (story-start spec).
  local first = fk.story and not fk.coop and not game.titled
  if first then game.story_start = game.story_start or { sibling = "mira" } end
  if fk.story and fk.coop and not game.titled then -- co-op: both games start in the field on the seed they share, no title
    game.titled, game.story_start = true, game.story_start or { sibling = "mira" }
  end
  game.graphics = graphics.load(fk.gfx.device())
  graphics.apply(game.graphics)
  comfort.load()
  audio.load()
  feel.reset()
  if fk.coop and not net.active() then -- co-op (docs/COOP.md): the relay's address from --coop / ?coop=
    local link = fk.net.connect(fk.coop)
    if link then net.start(link) else game.notice(S("coop.unreachable", fk.coop)) end
  end
  music.load({ surface = "music/surface.ogg", discovery = "music/discovery.ogg", danger = "music/danger.ogg" })
  music.play("surface", 4)
  for _, loop in ipairs({ game.wind, game.engine }) do fk.audio.stop(loop) end -- (a new run: the old loops end)
  game.engine = nil
  game.wind = fk.audio.play("wind_loop", { loop = true, bus = "ambient", volume = 0.45 })
  reverb.clear()
  reverb.zone({ center = { 6, 3, 4 }, radius = 7, room = 0.85, damping = 0.3, wet = 0.35 }) -- the beacon tower rings

  game.suit_model = fk.gfx.model("models/exosuit.glb")
  game.pose = fk.anim.pose(game.suit_model)
  local locomotion = anim.blend1d(game.suit_model, {
    { clip = "idle", at = 0 },
    { clip = "walk", at = game.WALK, events = { { at = 0.25, name = "foot_l" }, { at = 0.75, name = "foot_r" } } },
    { clip = "run", at = game.RUN, events = { { at = 0.25, name = "foot_l" }, { at = 0.75, name = "foot_r" } } },
  }, "speed")
  game.machine = anim.machine({ model = game.suit_model, start = "move", states = { move = { tree = locomotion } } })
  game.antenna = spring.new(2.2, 0.25)
  game.helmet = camera.helmet({ fov = comfort.current.fov })
  game.drone = camera.orbit({ distance = 12, height = 2 })
  game.view = "helmet" -- or "drone": the outside view, for orientation only
  game.frame_dt = 1 / 60

  game.ground = fk.gfx.mesh(shapes.plane(GROUND_SIZE, { 1, 1, 1 }, 4))
  game.deck = fk.gfx.texture("textures/test_ground.jpg")
  game.ship = fk.gfx.mesh(jump_ship.build())
  game.crate = fk.gfx.mesh(shapes.box(1.6, 1.6, 1.6, { 0.55, 0.5, 0.42 }))
  game.pillar = fk.gfx.mesh(shapes.box(0.8, 6, 0.8, { 0.6, 0.6, 0.62 }))
  game.beacon = fk.gfx.mesh(shapes.sphere(0.35, 16, { 1, 0.7, 0.35 }))
  game.spheres = fk.gfx.model("models/showcase_materials.glb")
  touch_view.init()

  -- The physics world: the deck, the beacon tower, the crates and the suit; beyond the deck, the world's own ground
  -- (terrain.follow).
  game.world = fk.physics.world({ gravity = { 0, -9.81, 0 } })
  game.world:add({ shape = "box", size = { GROUND_SIZE, 1, GROUND_SIZE }, position = { 0, -0.5, 0 }, friction = 0.8 })
  game.ground_tile, game.ground_view, game.plants, game.dug, game.weather = {}, {}, {}, {}, {}
  local story_start = game.story_start -- (story-start spec: a new game in the field; nil: the sandbox, on the range)
  if not story_start then game.world:add({ shape = "box", size = { 0.8, 6, 0.8 }, position = { 6, 3, 4 } }) end -- the tower
  game.crates = {}
  for i, p in ipairs(story_start and {} or CRATES) do
    local a = i * 0.35 -- half of the yaw i * 0.7
    game.crates[i] = game.world:add({ shape = "box", size = { CRATE_SIZE, CRATE_SIZE, CRATE_SIZE }, mass = CRATE_MASS,
      position = { p[1], CRATE_SIZE / 2, p[2] }, rotation = { 0, fk.math.sin(a), 0, fk.math.cos(a) }, friction = 0.6 })
  end
  local body = game.world:character({ radius = SUIT_RADIUS, height = SUIT_HEIGHT, position = { 0, SUIT_HEIGHT / 2, 0 },
    step = 0.5, slope = 40, push = 800 })
  sim.attach("physics", { state = function() return game.world:state() end, restore = function(data) game.world:restore(data) end })
  -- The range stands on a world of the current star system; its gravity is the world's.
  universe.install(function(g) game.world:gravity({ 0, -g, 0 }) end, game.story_start ~= nil)
  game.sky_sphere = fk.gfx.mesh(shapes.sphere(1, 24, { 1, 1, 1 }))

  game.suit = sim.create()
  sim.set(game.suit, "suit", { x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, fx = 0, fz = 1, wx = 0, wz = 0, lx = 0, lz = 1,
    scan_at = 0, body = body })
  chain.install(function() return sim.get(game.suit, "suit") end, function(x, y, z) -- the Exosuit deployed there
    local s = sim.get(game.suit, "suit")
    game.world:set(s.body, { position = { x, y + SUIT_HEIGHT / 2 + 0.05, z }, velocity = { 0, 0, 0 } })
    s.x, s.y, s.z, s.vx, s.vy, s.vz = x, y, z, 0, 0, 0
  end, game.world, story_start ~= nil)
  sensors.install()
  ecology.install()
  survival.install()
  fire.install()
  factions.install()
  settlements.install()
  artifacts.install()
  require("marvels").install() -- (after the ruins: their hazards come later in each world's list)
  require("dangers").install()
  require("secrets").install()
  thieves.install()
  dialogue.install()
  economy.install()
  living.install()
  research.install()
  require("crews").install()
  require("teleport").install()
  survival.install_codex()
  story.install()
  if story_start then story.state().sibling = story_start.sibling end -- (whom the Commander is looking for: saved)
  contracts.install()
  require("yard").install()
  require("story.search").install()
  require("story.ending").install()
  -- The station's survey of site i (landing-sites spec): its dangers, faint signatures, nearest settlement, ruin.
  local function scan(i)
    local u = universe.state()
    local key = u.seed .. "/" .. u.place .. (i > 1 and ("/" .. i) or "")
    local found, faint = sensors.survey(key)
    local out = {}
    for k = 1, math.min(3, #found) do out[k] = S("sites.danger", sensors.HAZARDS[found[k][1]].name, found[k][2]) end
    if #out == 0 then out[1] = S("sites.no_danger") end
    out[#out + 1] = S("sites.faint", faint)
    local line = table.concat(out, ", ")
    local near
    for _, s in ipairs(settlements.habitable() and settlements.of(key) or {}) do
      local d = math.sqrt(s.x * s.x + s.z * s.z)
      near = near and math.min(near, d) or d
    end
    if near then line = line .. S("sites.natives", near / 1000, factions.attitude(factions.of(key).natives):upper()) end
    local r = artifacts.of(key)
    return S("sites.scan", i, line .. S("sites.ruin", math.sqrt(r.x * r.x + r.z * r.z) / 1000))
  end
  local WORST = { storm = 5, sandstorm = 4, snow = 3, rain = 2, clear = 1 } -- (the weather the scan names)
  dialogue.register("sites", { start = {}, nodes = { sites = { -- (landing-sites spec: where on the world to set down)
    text = function()
      local g = universe.view()
      local b = g.sys.bodies[g.place]
      if #universe.sites() == 0 then return S("sites.none", b.name:upper()) end
      local worst = "clear"
      local ground = universe.ground()
      if ground then
        for _, k in ipairs(require("weather").kinds(ground.desc, g.air, (b.temperature or 288) < 268)) do
          if WORST[k] > WORST[worst] then worst = k end
        end
      end
      local about = S("weather." .. worst)
      for _, id in ipairs(b.marvels or {}) do
        local m = require("marvels").by_id[id]
        if m then about = about .. S("sites.marvel", m.name:upper()) end
      end
      local lines = {}
      for i = 1, math.min(3, #universe.sites()) do lines[i] = scan(i) end
      return S("sites.text", b.name:upper(), about) .. "\n" .. table.concat(lines, "\n")
    end,
    options = function()
      local out = {}
      for i, site in ipairs(universe.sites()) do
        out[#out + 1] = { S("sites.option", i, S("sites." .. site.label), math.floor(site.height)), act = function() universe.survey(nil, i) end }
      end
      if #out > 3 then table.remove(out) end -- (the menu has four keys: the last is to leave)
      out[#out + 1] = { S("sites.stay") }
      return out
    end } } })
  universe.on_survey = function() if not dialogue.open() then dialogue.menu("sites", "sites") end end
  sim.listen("survey_refused", function() game.notice(S("survey.refused")) end)
  ecology.ignite = function(x, z) if fire.dryness() > 0 then fire.ignite(x, z) end end -- (a flare in dry plants)
  sim.on("move", function(args) -- the wanted velocity and the direction the Commander looks (on foot only)
    local body = sim.get(game.suit, "suit")
    chain.walk_input(args.x, args.z) -- walking inside a doll: the human moves instead
    if not chain.on_foot() then args = { x = 0, z = 0, fx = body.lx, fz = body.lz } end
    body.wx, body.wz, body.lx, body.lz = args.x, args.z, args.fx, args.fz
  end)
  dig.install(game.world, function() return sim.get(game.suit, "suit") end, chain.on_foot)
  universe.can_jump = function() -- the jump drive is on the Jump Ship's bridge (no chain: the universe on its own)
    local state = chain.id and sim.alive(chain.id) and sim.get(chain.id, "chain")
    return not state or chain.current().kind == "jump_ship"
  end
  sim.on("scan", function()
    local body = sim.get(game.suit, "suit")
    if sim.tick < body.scan_at or chain.walking() then return end -- (on foot or at a doll's controls)
    body.scan_at = sim.tick + SCAN_COOLDOWN
    local d = chain.current()
    sim.emit("scan", { position = chain.on_foot() and { body.x, 0, body.z } or { d.x, d.y, d.z } })
    sensors.scan(d, true) -- the active ping (sensor-system spec)
  end)
  feel.listen(sim, feedback, -- every bundle plays on its event (mods add bundles to feedback)
    function() return game.listener() end)
  sim.listen("recall", function(e) chain.taken(game.chain_view or {}, e, feel.time) end) -- (seen to fly aboard)
  game.transit = {}
  transit.listen(game.transit, function() return feel.time end, function() return game.in_story() and not game.xr and game.view == "helmet" end)
  sim.listen("jump", function() game.jump_fx = 0 end) -- the streaks and the flash (presentation)
  for _, name in ipairs({ "dock", "arrived", "jump" }) do -- (crews spec: the crew about the Commander look out; one says a line)
    sim.listen(name, function()
      local who = game.officer_view and require("people.aboard").react(game.officer_view, feel.time)
      if who then game.notice(S("crew.says", who, S("crew.react." .. name))) end
    end)
  end
  game.ai, game.sway = {}, {}
  ship_ai.listen(sim, game.ai, function() return feel.time end, function(id)
    local d = chain.find(id)
    return d and d.kind
  end)
  warp.install() -- (fast-forward: back to 1x when something needs the Commander)
  sim.listen("scan", function() -- a scan swells the discovery theme for a while
    music.play("discovery", 2)
    game.discovery_until = feel.time + 25
  end)

  actions.define("move_x", { kind = "axis", negative = { "A", "Left" }, positive = { "D", "Right" }, gamepad = "leftx", touch = "stick_x" })
  actions.define("move_y", { kind = "axis", negative = { "W", "Up" }, positive = { "S", "Down" }, gamepad = "lefty", touch = "stick_y" })
  actions.define("sprint", { kind = "button", keys = { "Left Shift", "Right Shift" }, gamepad = { "a" }, touch = "sprint" })
  actions.define("scan", { kind = "button", keys = { "E" }, gamepad = { "x" }, touch = "scan" })
  actions.define("dig", { kind = "button", keys = { "G" }, gamepad = { "rightshoulder" }, touch = "dig" })
  actions.define("look_x", { kind = "axis", gamepad = "rightx" })
  actions.define("look_y", { kind = "axis", gamepad = "righty" })
  actions.define("view", { kind = "button", keys = { "V" }, gamepad = { "back" }, touch = "view" })
  actions.define("menu", { kind = "button", keys = { "Escape" }, gamepad = { "start" }, touch = "menu" })
  actions.define("map", { kind = "button", keys = { "M" }, gamepad = { "y" }, touch = "map" })
  actions.define("board_up", { kind = "button", keys = { "B" }, gamepad = { "dpup" }, touch = "board_up" }) -- to the parent doll's seat
  actions.define("board_down", { kind = "button", keys = { "N" }, gamepad = { "dpdown" }, touch = "board_down" }) -- to a child doll's seat
  actions.define("deploy", { kind = "button", keys = { "T" }, gamepad = { "dpright" }, touch = "deploy" })
  actions.define("lift", { kind = "axis", negative = { "C" }, positive = { "Space" } }) -- flying dolls up and down
  actions.define("teleport", { kind = "button", keys = { "P" }, touch = "teleport" }) -- Jump Ship <-> stations
  actions.define("autopilot", { kind = "button", keys = { "O" }, touch = "autopilot" })
  actions.define("warp", { kind = "button", keys = { "U" }, touch = "warp" }) -- fast-forward on autopilot (warp.lua)
  actions.define("skip", { kind = "button", keys = { "J" }, touch = "skip" }) -- skip to the autopilot's arrival
  actions.define("help", { kind = "button", keys = { "F1" }, touch = "help" }) -- the help screen (help.lua)
  actions.define("hud", { kind = "button", keys = { "I" } }) -- the visor's panels on and off (panels.lua)
  actions.define("use", { kind = "button", keys = { "F" }, gamepad = { "b" }, touch = "use" }) -- sit, doors, ramps, suit
  actions.define("stun", { kind = "button", keys = { "Q" }, gamepad = { "leftshoulder" }, touch = "stun" }) -- defensive tools
  actions.define("flare", { kind = "button", keys = { "C" }, gamepad = { "leftstick" }, touch = "flare" })
  actions.define("fire", { kind = "button", keys = { "Z" }, gamepad = { "righttrigger" }, touch = "fire" }) -- the sidearm
  actions.define("shield", { kind = "button", keys = { "Y" }, gamepad = { "lefttrigger" }, touch = "shield" })
  actions.define("seal", { kind = "button", keys = { "L" }, gamepad = { "rightstick" }, touch = "seal" }) -- all doors shut
  actions.define("workshop", { kind = "button", keys = { "K" }, touch = "workshop" }) -- craft, research (gamepad: none free yet)
  actions.define("outpost", { kind = "button", keys = { "H" }, touch = "outpost" }) -- unpack an outpost kit
  actions.define("codex", { kind = "button", keys = { "X" }, touch = "codex" })
  for i, pad in ipairs({ "a", "x", "y", "b" }) do -- a talk's (or a menu's) options
    actions.define("choice" .. i, { kind = "button", keys = { tostring(i) }, gamepad = { pad }, touch = "choice" .. i })
  end
  for i = 5, 9 do actions.define("choice" .. i, { kind = "button", keys = { tostring(i) } }) end -- (long menus: the teleport menu)
  actions.define("teleport_menu", { kind = "button", keys = { "F2" } }) -- the teleport menu, for testing (teleport.lua)
  actions.define("lift_up", { kind = "button", touch = "lift_up" }) -- touch: a flying doll's climb and dive
  actions.define("lift_down", { kind = "button", touch = "lift_down" })
  actions.define("recall", { kind = "button", keys = { "R" }, gamepad = { "dpleft" }, touch = "recall" })
  actions.define("save", { kind = "button", keys = { "F5" } })
  actions.define("perf", { kind = "button", keys = { "F3" } }) -- the performance overlay (the device pass: docs/PERFORMANCE.md)
  actions.define("load", { kind = "button", keys = { "F9" } })
  require("settings.controls").apply() -- the player's own key bindings
  menu.actions = { save = function() game.save() end, load = function() game.load() end }
  actions.touch_button("sprint", 0.86, 0.72, 0.09)
  actions.touch_button("scan", 0.72, 0.84, 0.07)
  actions.touch_button("dig", 0.6, 0.9, 0.06)
  actions.touch_button("stun", 0.48, 0.9, 0.05)
  actions.touch_button("flare", 0.37, 0.9, 0.05)
  actions.touch_button("fire", 0.72, 0.72, 0.05)
  actions.touch_button("shield", 0.25, 0.78, 0.05)
  actions.touch_button("seal", 0.48, 0.9, 0.05)
  actions.touch_button("workshop", 0.37, 0.78, 0.05)
  actions.touch_button("outpost", 0.25, 0.9, 0.05)
  actions.touch_button("codex", 0.94, 0.57, 0.05)
  for i = 1, 4 do actions.touch_button("choice" .. i, 0.19 + i * 0.12, 0.42, 0.05) end
  actions.touch_button("menu", 0.94, 0.1, 0.06)
  actions.touch_button("help", 0.82, 0.1, 0.05)
  actions.touch_button("view", 0.94, 0.27, 0.05)
  actions.touch_button("map", 0.94, 0.42, 0.05)
  -- at a doll's controls (touch-controls spec: a layout per doll, chosen each frame in game.input)
  actions.touch_button("board_up", 0.74, 0.6, 0.06)
  actions.touch_button("board_down", 0.86, 0.8, 0.07)
  actions.touch_button("deploy", 0.72, 0.88, 0.06)
  actions.touch_button("recall", 0.6, 0.92, 0.05)
  actions.touch_button("autopilot", 0.86, 0.6, 0.06)
  actions.touch_button("warp", 0.74, 0.42, 0.05)
  actions.touch_button("skip", 0.86, 0.42, 0.05)
  actions.touch_button("teleport", 0.6, 0.74, 0.05)
  actions.touch_button("use", 0.6, 0.6, 0.05)
  actions.touch_button("lift_up", 0.52, 0.72, 0.05)
  actions.touch_button("lift_down", 0.52, 0.88, 0.05)
  game.control = { x = 0, z = 0, fx = 0, fz = 1 }
  if first then
    game.titled = true
    title.open(fk.storage.load("save_quick") ~= nil, fk.story)
  end
end

-- What the rooms show of the Commander's finds (interior/style.lua): a painting for each world landed on, in that
-- world's own colour where it has been seen this session (else a colour from its name), and the artifacts.
local function hue_of(r, g, b)
  local hi, lo = math.max(r, g, b), math.min(r, g, b)
  if hi - lo < 1e-4 then return 0 end
  local h = hi == r and (g - b) / (hi - lo) % 6 or hi == g and (b - r) / (hi - lo) + 2 or (r - g) / (hi - lo) + 4
  return h / 6
end
game.hue_of = hue_of
game.world_hues = {}
interior.context = function()
  local found = survival.id and sim.alive(survival.id) and survival.state().found or { worlds = {}, artifacts = {} }
  local g, key = universe.ground(), sensors.id and sim.alive(sensors.id) and sensors.state().world
  if g and key and not game.world_hues[key] then game.world_hues[key] = hue_of(g.surface:color(g.up[1], g.up[2], g.up[3])) end
  local keys, artifacts = {}, 0
  for k in pairs(found.worlds) do keys[#keys + 1] = k end
  for _ in pairs(found.artifacts) do artifacts = artifacts + 1 end
  table.sort(keys)
  local worlds = {}
  for i = #keys, 1, -1 do
    local k = keys[i]
    local h = fk.hash("painting", k)
    worlds[#worlds + 1] = { (h % 1000) / 1000, game.world_hues[k] or (h // 1000 % 1000) / 1000 }
  end
  return { rev = #keys * 16 + artifacts, worlds = worlds, artifacts = artifacts }
end

function game.listener() return { position = game.suit_position(), mass = 1 } end

function game.suit_position()
  local body = sim.get(game.suit, "suit")
  return { body.x, body.y, body.z }
end

-- A short notice at the top of the screen ("Game saved"), fading out.
function game.notice(text)
  game.toast = { text = text, fade = tween.new(1, 0, 2.5, "cubic_in_out") }
  fk.audio.play("ui_confirm", { bus = "ui", volume = 0.7 })
end

-- Saves between ticks, so the snapshot is a whole tick.
function game.save()
  save.write("quick")
  game.notice("Game saved")
end

-- Whether this is a story game (started by a player), from its saved state.
function game.in_story() return story.id ~= nil and sim.alive(story.id) and story.state().sibling ~= nil end

-- A new story game (story-start spec): o = {sibling = "castor" | "mira", death = "clone" | "legacy" (kept as the
-- setting), seed (the new universe's; else the current one)}. Starts in the field (chain.field).
function game.new_game(o)
  if o.seed then fk.seed(o.seed) end
  if o.death then
    local setting = survival.setting()
    setting.death = o.death
    survival.save_setting(setting)
  end
  game.story_start = { sibling = o.sibling == "castor" and "castor" or "mira" }
  sim.reset()
  actions.reset()
  game.init()
end

-- Legacy mode, after the run ended: a new Commander on a new run (the codex stays in fk.storage).
function game.new_run()
  sim.reset()
  actions.reset()
  game.init()
  game.notice("A new Commander")
end

function game.load()
  if not save.read("quick") then return game.notice("No saved game yet") end
  chain.settle_walk() -- (a game saved aboard an interior since rebuilt: on its floor again)
  local s = sim.get(game.suit, "suit")
  game.control = { x = s.wx, z = s.wz, fx = s.lx, fz = s.lz } -- the input compares against the loaded wish
  game.helmet.yaw, game.helmet.pitch = math.atan(s.lx, s.lz), 0  -- look where the loaded suit looked
  game.notice("Game loaded")
end

-- Turns the view (the helmet, or the drone in the outside view) by the mouse, the right stick or the look finger.
local function look()
  local w, h = fk.gfx.size()
  local dt = game.frame_dt
  local right = actions.value("look_x") * 2.6 * dt
  local up = -actions.value("look_y") * 2.0 * dt
  if game.captured then
    local _, _, mdx, mdy = fk.input.mouse()
    right, up = right + mdx * 3.0, up - mdy * 3.0 * h / w
  end
  local tdx, tdy = actions.touch_look()
  right, up = right + tdx * 4.0, up - tdy * 4.0 * h / w
  if game.view == "drone" then game.drone:look(right, up) else game.helmet:look(right, up, dt) end
  if not chain.on_foot() and not chain.walking() and game.view ~= "drone" then -- in a seat: the head turns only so far from the doll's front
    local yaw = (game.helmet.yaw + math.pi) % (2 * math.pi) - math.pi
    game.helmet.yaw = math.max(-cockpit.LOOK, math.min(cockpit.LOOK, yaw))
  end
end

-- Input becomes commands, only when something changes. Walking goes towards where the Commander looks.
-- The menu and the outside view hold the suit: they are for looking only.
-- The touch buttons for where the Commander is (touch-controls spec): on foot run, scan, dig and up to the Walker; at a
-- doll's controls up and down the chain, deploy and recall what there is, autopilot and teleport where they lead,
-- climb and dive in flying dolls. Menu, view and map always.
function game.touch_layout()
  local names = { "menu", "view", "map", "codex", "help" }
  local function add(name, ok) if ok then names[#names + 1] = name end end
  add("board_up", chain.up() ~= nil)
  add("use", chain.use_hint() ~= nil)
  if dialogue.open() then
    for i = 1, #dialogue.options() do add("choice" .. i, true) end
    actions.touch_layout(names)
    return names
  end
  if chain.walking() then
    add("sprint", true) add("seal", true) add("workshop", true)
  elseif chain.on_foot() then
    add("sprint", true) add("scan", true) add("dig", true) add("stun", true) add("flare", true)
    add("fire", true) add("shield", true)
    add("outpost", (economy.state().items.outpost or 0) > 0) add("workshop", economy.outpost_near() ~= nil)
  else
    local c = chain.current()
    local ctl = dolls.by_id[c.kind].controller
    add("board_down", chain.down() ~= nil)
    add("flare", true) add("seal", true) add("workshop", true)
    add("deploy", chain.next_kind() ~= nil)
    add("recall", chain.down() ~= nil)
    add("autopilot", chain.autopilot_target() ~= nil and ctl and ctl.kind ~= "orbit" and ctl.kind ~= "fixed")
    add("warp", warp.allowed()) add("skip", warp.allowed())
    add("teleport", chain.teleport_target() ~= nil)
    add("lift_up", ctl and ctl.kind == "flight") add("lift_down", ctl and ctl.kind == "flight")
  end
  actions.touch_layout(names)
  return names
end

function game.input()
  actions.update()
  if title.active then -- the title screen: its choices only
    for i = 1, 4 do
      if actions.pressed("choice" .. i) then title.choose(i, game) end
    end
    return
  end
  local send = net.active() and net.send or sim.send -- (co-op: commands go through the lockstep)
  if net.active() and (net.me or 1) > 1 then -- a co-pilot: the controls of another doll (B / N: the next or the last)
    if actions.pressed("menu") then menu.toggle() end
    if actions.pressed("board_up") or actions.pressed("board_down") then send("pilot", { dir = actions.pressed("board_down") and -1 or 1 }) end
    local x, y = actions.value("move_x"), actions.value("move_y")
    local lift = math.max(-1, math.min(1, actions.value("lift") + (actions.held("lift_up") and 1 or 0) - (actions.held("lift_down") and 1 or 0)))
    local d, last = { throttle = -y, turn = -x, lift = lift }, game.drive or {}
    if d.throttle ~= last.throttle or d.turn ~= last.turn or d.lift ~= last.lift then game.drive = d send("drive", d) end
    look()
    return
  end
  if help.open or (actions.pressed("help") and not menu.open) then -- the help screen takes the keys it uses
    if help.open then help.update(actions.pressed("help"), actions.pressed("menu"))
    elseif help.toggle() then feel.play(feedback.help, game.listener().position, 1, game.listener()) end
  elseif navmap.open then -- the maps take the controls; the suit holds still
    local target = navmap.update(game.frame_dt)
    if target and target.survey then send("survey", { place = target.survey })
    elseif target then send("jump", target) end
    if actions.pressed("map") and navmap.open then navmap.toggle() end
  elseif actions.pressed("menu") then menu.toggle()
  elseif actions.pressed("map") and not menu.open then navmap.toggle() end
  if actions.pressed("save") and not net.active() then game.save() end -- (co-op: a load would part the games)
  if actions.pressed("load") and not net.active() then game.load() end
  if actions.pressed("view") and not menu.open then
    game.view = game.view == "drone" and "helmet" or "drone"
    game.drone.yaw = game.helmet.yaw -- the drone starts behind the Commander, looking the same way
  end
  -- The mouse is captured once it is used, and stays captured for keyboard play; touch and the menu release it.
  local device = fk.input.device()
  local capture = not menu.open and device ~= "touch" and (device == "mouse" or game.captured == true)
  if capture ~= game.captured then
    fk.input.capture(capture)
    game.captured = capture
  end
  local busy = transit.busy(game.transit) or menu.open or navmap.open or dialogue.open() or help.open -- (in a talk or menu the suit holds still; its options are keys 1 to 4, and to 9 in long menus)
  if not busy then look() end
  local x, y = actions.value("move_x"), actions.value("move_y")
  local len = math.sqrt(x * x + y * y)
  if len > 1 then x, y = x / len, y / len end
  local speed = actions.held("sprint") and game.RUN or game.WALK
  if busy or game.view == "drone" then x, y = 0, 0 end
  local forward, right = game.helmet:ground_axes()
  local wx, wz = (right[1] * x - forward[1] * y) * speed, (right[3] * x - forward[3] * y) * speed
  local fx, fz = math.floor(forward[1] * 1000 + 0.5) / 1000, math.floor(forward[3] * 1000 + 0.5) / 1000
  local c = game.control
  if wx ~= c.x or wz ~= c.z or fx ~= c.fx or fz ~= c.fz then
    game.control = { x = wx, z = wz, fx = fx, fz = fz }
    send("move", { x = wx, z = wz, fx = fx, fz = fz })
  end
  if actions.pressed("scan") and not busy and game.view == "helmet" then send("scan", {}) end
  if actions.pressed("dig") and not busy and game.view == "helmet" then send("dig", {}) end
  game.touch_layout()
  if actions.pressed("use") and not busy then
    if survival.state().over then return game.new_run() end -- (Legacy mode: the run ended; a new Commander)
    local pointed = chain.walking() and require("dialogue.crew").pointed
    send("use", { person = pointed and pointed.person }) -- (crews: the person faced, checked by the simulation)
  end
  if actions.pressed("stun") and not busy then send("stun", {}) end
  if actions.pressed("seal") and not busy then send("seal", {}) end
  for _, name in ipairs({ "workshop", "outpost", "codex", "teleport_menu" }) do
    if actions.pressed(name) and not busy then send(name, {}) end
  end
  if dialogue.open() then
    for i = 1, 9 do
      if actions.pressed("choice" .. i) then send("choose", { option = i }) end
    end
  end
  if actions.pressed("hud") and not busy then panels.shown = not panels.shown end
  if actions.pressed("flare") and not busy then send("flare", {}) end
  if actions.pressed("fire") and not busy then send("fire", {}) end
  if actions.pressed("shield") and not busy then send("shield", {}) end
  if not chain.on_foot() and not chain.walking() then -- at a doll's controls: the move keys steer it (vehicle controllers)
    local lift = (busy or game.view == "drone") and 0 or
      math.max(-1, math.min(1, actions.value("lift") + (actions.held("lift_up") and 1 or 0) - (actions.held("lift_down") and 1 or 0)))
    local d = { throttle = -y, turn = -x, lift = lift }
    local last = game.drive or {}
    if d.throttle ~= last.throttle or d.turn ~= last.turn or d.lift ~= last.lift then
      game.drive = d
      send("drive", d)
    end
  end
  if not busy then -- the Fukuruma chain (doll-chain spec): the commands aim at what chain.lua picks
    local up, down, kind = chain.up(), chain.down(), chain.next_kind()
    if actions.pressed("board_up") and up then send("board", { id = up }) end
    if actions.pressed("board_down") and down then send("board", { id = down }) end
    if actions.pressed("deploy") and kind then send("deploy", { kind = kind }) end
    if actions.pressed("recall") and down then send("recall", { id = down }) end
    local node, goal = chain.teleport_target(), chain.autopilot_target()
    if actions.pressed("teleport") and node then send("teleport", { id = node }) end
    if actions.pressed("autopilot") and goal then send("autopilot", { id = goal }) end
  end
  warp.update()
  if not busy and (actions.pressed("warp") and warp.cycle() or actions.pressed("skip") and warp.skip()) then
    local c = chain.current()
    feel.play(feedback.warp, { c.x, c.y, c.z }, 1, game.listener())
  end
end

-- The suit accelerates towards the wanted velocity and turns to face where the Commander looks; the physics
-- character moves it (sliding along walls, climbing steps, pushing crates), so its velocity is what it really
-- made. Then the world steps, and new hard touches become impact events.
function game.tick()
  local dt = sim.dt
  local suit = sim.get(game.suit, "suit")
  local at = chain.suit_out() and suit or chain.current() -- the ground streams in where the Commander is
  terrain.follow(game.ground_tile, game.world, universe.ground(), at.x, at.z)
  local u = universe.state()
  dig.tick(game.world, universe.key())
  chain.tick(universe.key())
  require("crews").tick()
  sensors.tick(universe.key())
  ecology.tick(survival.hurt)
  fire.tick(universe.key(), survival.hurt)
  settlements.tick(survival.hurt)
  artifacts.tick(survival.hurt)
  require("marvels").tick(survival.hurt)
  require("dangers").tick(survival.hurt)
  thieves.tick(universe.key())
  rivals.tick(universe.key())
  if game.in_story() then contracts.tick() end
  economy.tick(survival.restore)
  research.tick()
  story.tick()
  living.tick()
  survival.tick()
  for _, b in sim.each(chain.suit_out() and "suit" or "suit_away") do -- the suit waits where it was left
    local dx, dz = b.wx - b.vx, b.wz - b.vz
    local d = math.sqrt(dx * dx + dz * dz)
    local step = ACCEL * dt
    if d <= step then b.vx, b.vz = b.wx, b.wz
    else b.vx, b.vz = b.vx + dx / d * step, b.vz + dz / d * step end
    b.vy = b.vy + game.world:gravity()[2] * dt
    local p, grounded = game.world:move(b.body, { b.vx * dt, b.vy * dt, b.vz * dt }, dt)
    b.vx, b.vz = (p[1] - b.x) / dt, (p[3] - b.z) / dt
    if grounded then b.vy = 0 end
    b.x, b.y, b.z = p[1], p[2] - SUIT_HEIGHT / 2, p[3]
    local fx, fz = b.fx + (b.lx - b.fx) * 0.2, b.fz + (b.lz - b.fz) * 0.2
    local f = math.sqrt(fx * fx + fz * fz)
    if f > 1e-6 then b.fx, b.fz = fx / f, fz / f end
  end
  for _, hit in ipairs(game.world:step(dt, 150)) do
    sim.emit("impact", { position = hit.point, strength = math.min(1, hit.impulse / 1500) })
  end
end

-- Where the suit is drawn: between the last two ticks (alpha), facing its direction.
local function suit_matrix(body, alpha)
  return mat4.multiply(mat4.translation(body.x + body.vx * sim.dt * (alpha - 1), body.y, body.z + body.vz * sim.dt * (alpha - 1)),
    mat4.rotation_y(math.atan(body.fx, body.fz)))
end

-- The suit: animation from its speed, footstep effects at the feet, the antenna on a spring. Seen from inside,
-- its head is hidden (scaled to nothing), so the Commander sees the suit's shoulders, arms and chest.
-- Returns the model matrix and the speed.
local function draw_suit(body, alpha, dt)
  local speed = math.sqrt(body.vx * body.vx + body.vz * body.vz)
  local model = suit_matrix(body, alpha)
  for _, event in ipairs(game.machine:update(dt, { speed = speed })) do
    local foot = game.pose:global(event == "foot_l" and "foot_l" or "foot_r")
    local x, _, z = mat4.apply(model, foot[13], foot[14], foot[15])
    feel.play(feedback.footstep, { x, 0.05, z }, math.min(1, 0.35 + speed / game.RUN), game.listener())
  end
  game.machine:apply(game.pose)
  local sway = game.antenna:update(-speed * 0.06, dt)
  game.pose:rotate("antenna", { 1, 0, 0 }, sway)
  local head = game.pose:global("head")
  if game.view == "helmet" and chain.on_foot() then game.pose:scale("head", 0) end
  fk.gfx.draw(game.suit_model, model, { pose = game.pose })
  return model, speed, head
end

-- The eyes: in the animated head, with the head bob scaled by the comfort setting.
local function eye_position(model, head)
  local hx, hy, hz = mat4.apply(head, EYE[1], EYE[2], EYE[3])
  local ax, ay, az = mat4.apply(model, hx, hy, hz)
  local sx, sy, sz = mat4.apply(model, EYE[1], 3.1 + EYE[2], EYE[3]) -- the same point with the head at rest
  local k = comfort.current.head_bob
  return { sx + (ax - sx) * k, sy + (ay - sy) * k, sz + (az - sz) * k }
end

-- The sky over the range: the real star of the current system, the world's air, its other bodies and the stars.
local function draw_sky()
  local t = sim.tick * sim.dt
  local light = universe.light(t)
  local w = game.now -- this frame's weather (game.draw)
  if w and light.atmosphere then
    local a = light.atmosphere
    if a.clouds then a.clouds.cover = math.min(0.85, a.clouds.cover + w.look.cover) end
    local g = universe.ground()
    a.fog = w.look.fog and { density = w.look.fog.density, height = w.look.fog.height, -- (lying on the range's ground)
      base = g and -g.centre[2] - g.radius or 0 }
  end
  local b = light.background
  fk.gfx.clear(b[1], b[2], b[3])
  if light.atmosphere then fk.gfx.atmosphere(light.atmosphere) end
  local flash = w and w.flash or 0 -- lightning: the sky and the land light up
  if light.sun.intensity > 0 then fk.gfx.sun(light.sun) else fk.gfx.sun({ direction = { 0, 1, 0 }, intensity = 0 }) end
  local L = require("interior.style").LAMPS
  local moody = chain.walking() and require("interior.style").of(chain.walk_kind()) and L
  local sky = light.ambient.sky -- seated: the cabin's fill follows the daylight outside, so it reads as bright as the view
  local cabin = not chain.walking() and game.cockpit_now and L.ambient_power + 0.6 * (0.21 * sky[1] + 0.72 * sky[2] + 0.07 * sky[3]) * (game.daylight or 1)
  fk.gfx.ambient({ sky = sky, ground = light.ambient.ground, intensity = (1 + 6 * flash) * (game.daylight or 1),
    indoor = (moody or cabin) and L.ambient or nil, indoor_intensity = cabin or moody and L.ambient_power or nil }) -- (styled dolls: a soft cool fill)
  fk.gfx.sky(universe.view().map, { strength = light.stars, rotation = light.galaxy_rotation })
  if light.sun2 then fk.gfx.sun2(light.sun2) end
  local _, h = fk.gfx.size()
  universe.draw_sky(t, game.sky_sphere, light, h / (2 * math.tan(math.rad(comfort.current.fov) / 2)))
end

local function draw_stage(dt)
  draw_sky()
  local g0 = universe.ground() -- the world's own mood (archetypes.lua): its grade, and motes in the air on foot
  archetypes.grade(g0 and g0.desc.class)
  if g0 and chain.on_foot() and game.view == "helmet" then archetypes.motes(g0.desc.class, game.eye or { 0, 2, 0 }) end
  if game.in_story() then return end -- (the pad, its crates, tower, spheres and model ship are the sandbox's)
  fk.gfx.light({ position = { 6, 5.8, 4 }, color = { 1, 0.62, 0.3 }, intensity = 22, radius = 14 })
  fk.gfx.draw(game.ground, mat4.identity(), { texture = game.deck, roughness = 0.9 })
  for _, id in ipairs(game.crates) do
    local c = game.world:get(id)
    fk.gfx.draw(game.crate, frames.matrix(c.rotation, c.position, 1), { roughness = 0.8 })
  end
  fk.gfx.draw(game.pillar, mat4.translation(6, 3, 4), { roughness = 0.5, metalness = 0.3 })
  fk.gfx.draw(game.beacon, mat4.translation(6, 6.35, 4), { emission = { 8, 4, 1.2 } })
  fk.gfx.draw(game.spheres, mat4.translation(-7, 0, 12))
  game.ship_angle = (game.ship_angle or 0) + dt * 0.3
  fk.gfx.draw(game.ship, mat4.multiply(mat4.translation(-30, 20, 95), mat4.multiply(mat4.rotation_y(game.ship_angle),
    mat4.multiply(mat4.rotation_x(0.15), { 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 1 }))), { roughness = 0.35, metalness = 0.6 })
end

function game.draw(alpha, dt)
  dt = dt or 0
  -- the floating origin (fk.gfx.origin): far from the range, positions are drawn relative to a point near the eye
  -- (last frame's, on a 4 km grid), so a bridge 30,000 km up keeps its precision
  local e, o = game.eye or { 0, 0, 0 }, { 0, 0, 0 }
  if e[1] * e[1] + e[2] * e[2] + e[3] * e[3] > 16000 * 16000 then
    for k = 1, 3 do o[k] = math.floor(e[k] / 4096 + 0.5) * 4096 end
  end
  fk.gfx.origin(o[1], o[2], o[3])
  local xr = fk.input.xr() -- a VR headset (webxr spec): both eyes, and the player's head is the Commander's head
  if xr then
    local q = xr.rotation -- the head's forward (WebXR's -z), turned half round about y into these axes (+z forward)
    local fx = -2 * (q.x * q.z + q.w * q.y)
    local fy = -2 * (q.y * q.z - q.w * q.x)
    local fz = -(1 - 2 * (q.x * q.x + q.y * q.y))
    game.helmet.yaw, game.helmet.pitch = math.atan(-fx, -fz), math.asin(math.max(-1, math.min(1, fy)))
    fk.gfx.stereo(xr.ipd)
  elseif game.xr then
    fk.gfx.stereo()
  end
  game.xr = xr ~= nil
  game.frame_dt = dt > 0 and dt or game.frame_dt
  local pdt = feel.update(dt) -- presentation time: 0 during hit-pause
  fk.gfx.particles(pdt)
  local body = sim.get(game.suit, "suit")
  local g, v = universe.ground(), universe.view()
  local site = v.place and v.sys.bodies[v.place]
  game.now = g and weather.present(game.weather, { seed = v.seed, desc = g.desc, air = v.air, t = sim.tick * sim.dt,
    cold = site and (site.temperature or 288) < 268, dt = pdt, eye = { body.x, body.y + 3, body.z }, wind = { 0.8, 0.35 },
    share = fk.gfx.settings().max_particles / 12000 }) or nil
  game.daylight = chain.walking() and 0.8 or dig.daylight(game.world, { body.x, body.y + 3.2, body.z })
  draw_stage(pdt)
  local model, speed, head
  if chain.suit_out() then model, speed, head = draw_suit(body, alpha, pdt)
  else model, speed, head = mat4.translation(body.x, body.y, body.z), 0, mat4.identity() end
  local w, h = fk.gfx.size()
  local view, projection
  if game.view == "drone" then
    local seated, target = not chain.on_foot() and chain.current(), { model[13], model[14], model[15] }
    if seated then -- the drone circles the doll the Commander sits in, at a distance scaled to its size
      local size = dolls.by_id[seated.kind].size_m
      target, game.drone.distance, game.drone.height = { seated.x, seated.y, seated.z }, size * 1.8, size * 0.4
    else
      game.drone.distance, game.drone.height = 12, 2
    end
    view, projection = game.drone:matrices(target, w / h)
  else
    game.helmet.fov = comfort.current.fov
    local copilot = net.active() and (net.me or 1) > 1 and chain.pilot(net.me) -- (co-op: a co-pilot sits in their own doll)
    local walk = not copilot and chain.walking()
    local seated = copilot or (not chain.on_foot() and not walk and chain.current())
    local eye = seated and chain.seat(seated) or eye_position(model, head) -- at a doll's controls: its seat
    if seated and not game.xr then eye[2] = eye[2] + chain.bob(seated) * comfort.current.head_bob end
    local turn = seated and seated.yaw or 0
    if walk then -- on foot inside a doll: a human's eyes in its rooms (or in a lift between two decks)
      eye, turn = chain.walk_eye(chain.find(walk.doll), walk)
    end
    local way, way_yaw, way_pitch = transit.view(game.transit, eye, feel.time) -- (changing dolls: the shuttle's way there)
    local level = game.helmet.pitch
    if way then eye, walk, seated, turn, game.helmet.pitch = way, nil, nil, way_yaw - game.helmet.yaw, way_pitch end
    game.eye = eye
    local look = game.helmet.yaw -- in a seat or inside a doll, the head turns from the doll's front
    game.helmet.yaw = look + turn
    local shake = { feel.shake() }
    if game.xr then shake = { 0, 0, 0, 0, 0 } end -- in VR the head is never moved by effects (CONCEPT 6.5)
    if seated and not game.xr then -- the cabin sways with the doll (comfort: head bob)
      local roll, pitch = chain.sway(game.sway, seated, dt)
      shake[3], shake[2] = shake[3] + roll * comfort.current.head_bob, shake[2] + pitch * comfort.current.head_bob
    end
    local ride = walk and (walk.ride or walk.lift)
    if ride and ride.v and not game.xr and dt > 0 then -- riding: pressed back as it speeds up, forward as it brakes
      local push = math.max(-0.04, math.min(0.04, -(ride.v - (game.ride_v or 0)) / dt * 0.004))
      game.ride_push = (game.ride_push or 0) + (push - (game.ride_push or 0)) * math.min(1, dt * 4)
      game.ride_v = ride.v
      shake[2] = shake[2] + game.ride_push * comfort.current.head_bob
    else game.ride_v, game.ride_push = nil, nil end
    view, projection = game.helmet:matrices(eye, w / h, shake)
    game.helmet.yaw, game.helmet.pitch = look, level
    local loud = seated and chain.engine(seated) or 0 -- the engines heard from the seat
    if loud > 0 and not game.engine then game.engine = fk.audio.play("engine_loop", { loop = true, bus = "ambient", volume = 0 }) end
    if game.engine then
      if loud > 0 then fk.audio.set(game.engine, { volume = 0.6 * loud })
      else fk.audio.stop(game.engine) game.engine = nil end
    end
  end
  fk.gfx.camera(view, projection)
  local inv_x, inv_y, inv_z = -(view[1] * view[13] + view[2] * view[14] + view[3] * view[15]),
    -(view[5] * view[13] + view[6] * view[14] + view[7] * view[15]), -(view[9] * view[13] + view[10] * view[14] + view[11] * view[15])
  local half_fov = math.rad(game.view == "drone" and game.drone.fov or comfort.current.fov) / 2
  terrain.draw(game.ground_view, universe.globe(), { inv_x, inv_y, inv_z }, { -view[3], -view[7], -view[11] },
    math.atan(math.tan(half_fov) * math.sqrt(1 + (w / h) * (w / h))), h / (2 * math.tan(half_fov)), false,
    { digs = dig.nearest({ inv_x, inv_y, inv_z }), wet = game.now and game.now.look.wet, snow = game.now and game.now.look.snow,
      dust = game.now and game.now.look.dust })
  dig.draw(game.dug, universe.ground(), pdt, function(x, z) return game.world:height(x, z) end)
  dig.lamp(game.world, { inv_x, inv_y, inv_z })
  game.chain_view = game.chain_view or {}
  if game.view ~= "helmet" then game.transit.way, game.transit.pending = nil, nil end -- (the drone's view: no way to wait for)
  local way = game.transit.way
  game.chain_view.outside = way -- (on the way between two dolls: both are seen from outside)
  if way then -- the shuttle's cabin round the eye
    game.shuttle = game.shuttle or fk.gfx.mesh(hull.build(transit.CABIN, 1))
    fk.gfx.draw(game.shuttle, mat4.multiply(mat4.translation(game.eye[1], game.eye[2] - interior.EYE, game.eye[3]),
      mat4.rotation_y(math.atan(-view[3], -view[11]))), { roughness = 0.4, metalness = 0.5, slice = "local" })
  end
  chain.draw(game.chain_view, { inv_x, inv_y, inv_z }, feel.time)
  game.creature_view = game.creature_view or {}
  ecology.draw(game.creature_view, { inv_x, inv_y, inv_z }, feel.time)
  fire.draw({ inv_x, inv_y, inv_z }, pdt, feel.time)
  if not chain.walking() then environment.draw({ inv_x, inv_y, inv_z }, chain.ground) end -- (gas and hot haze; not indoors)
  game.settlement_view, game.ruin_view, game.boarder_view = game.settlement_view or {}, game.ruin_view or {}, game.boarder_view or {}
  settlements.draw(game.settlement_view, { inv_x, inv_y, inv_z })
  artifacts.draw(game.ruin_view, { inv_x, inv_y, inv_z }, feel.time)
  game.secret_view = game.secret_view or {}
  require("secrets").draw(game.secret_view, { inv_x, inv_y, inv_z }, feel.time)
  game.danger_view = game.danger_view or {}
  require("dangers").draw(game.danger_view, { inv_x, inv_y, inv_z }, feel.time)
  game.search_view = game.search_view or {}
  require("story.search").draw(game.search_view, { inv_x, inv_y, inv_z }, game.suit_model)
  game.marvel_view = game.marvel_view or {}
  require("marvels").draw(game.marvel_view, { inv_x, inv_y, inv_z }, feel.time)
  thieves.draw(game.boarder_view, chain.interior_frame)
  game.rival_view = game.rival_view or {}
  rivals.draw(game.rival_view, { inv_x, inv_y, inv_z })
  game.outpost_view = game.outpost_view or {}
  economy.draw(game.outpost_view, { inv_x, inv_y, inv_z })
  game.cockpits = game.cockpits or {}
  game.cockpit_now = nil
  local copilot = net.active() and (net.me or 1) > 1 and chain.pilot(net.me)
  local walk = not copilot and chain.walking()
  local inside = not way and (copilot or walk and chain.find(walk.doll) or (not chain.on_foot() and chain.current()))
  if inside and game.view == "helmet" then -- the doll's cockpit at the seat and, on foot, its rooms (vessel-interiors spec)
    local kind = walk and chain.walk_kind(walk) or inside.kind
    local deck = walk and walk.deck or not walk and interior.layout(kind).seat_deck -- (seated: the seat's deck)
    local frame = chain.interior_frame(inside, walk and walk.docked, deck)
    local layout = walk and chain.walk_layout(walk) or interior.deck(kind, deck) -- (the deck the Commander walks)
    local open = chain.door_open(kind, walk and walk.deck)
    if walk then -- the rooms near the Commander, streamed in and out (kilometre-long hangars reach into the planetary slice)
      game.room_cache = game.room_cache or {}
      local here = kind .. "#" .. (layout.deck or 1)
      game.room_cache[here] = game.room_cache[here] or {}
      for other in pairs(game.room_cache) do if other ~= here then game.room_cache[other] = nil end end -- (another deck's rooms go)
      local near = interior.stream(game.room_cache[here], layout, walk.x, walk.z, function(name) return not open(name) end, fk.gfx.mesh)
      if layout.length > 400 then fk.gfx.slices({ planetary = { frames.LOCAL_FAR, frames.PLANETARY[2] } }) end -- (no gap from orbit)
      local m = chain.frame_matrix(frame)
      game.tram_view = game.tram_view or {}
      if not walk.docked or layout.hull_true then require("tram").draw(game.tram_view, layout, frame, walk) end -- (the cars wait at every stop)
      if walk.docked and layout.hull_true then -- inside a hull-true doll docked in its parent: its hull around the rooms
        game.docked_hull = game.docked_hull or {}
        local def = dolls.by_id[walk.docked]
        local base = chain.interior_frame(inside, walk.docked, deck)
        local o = layout.origin or { 0, 0 }
        local at = chain.frame_point(base, -o[1], -layout.level, -o[2]) -- (the docked doll's own origin)
        chain.draw_hull(game.docked_hull, def, chain.frame_matrix({ x = at[1], y = at[2], z = at[3], yaw = base.yaw }),
          chain.docked_hold(inside, walk.docked), game.eye)
        local berth, pf = interior.layout(inside.kind), chain.interior_frame(inside) -- (and the hall it stands in round it)
        for i, r in ipairs(berth.rooms) do
          if r.docked == walk.docked then
            if not game.docked_hull.hall then
              local mesh, glow = interior.room_mesh(berth, i, function() return true end)
              game.docked_hull.hall, game.docked_hull.hall_glow = fk.gfx.mesh(mesh), #glow.indices > 0 and fk.gfx.mesh(glow)
            end
            local pm = chain.frame_matrix(pf)
            fk.gfx.draw(game.docked_hull.hall, pm, { roughness = 0.7, metalness = 0.2, indoor = true, slice = "planetary" })
            if game.docked_hull.hall_glow then
              fk.gfx.draw(game.docked_hull.hall_glow, pm, { emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, indoor = true, slice = "planetary" })
            end
          end
        end
      end
      game.walk_frame = frame
      if layout.hull_true and kind == "jump_ship" then -- the stations' cues: green while aboard, amber once out
        local tv = game.tram_view
        tv.cue_stand = tv.cue_stand or fk.gfx.mesh(hull.build({ { "box", at = { 0, -0.6, 0 }, size = { 0.3, 1.2, 0.3 }, color = { 0.42, 0.44, 0.48 } } }, 1))
        tv.cue_on = tv.cue_on or fk.gfx.mesh(hull.build({ { "box", at = { 0, 0, 0 }, size = { 0.8, 0.5, 0.08 }, color = { 0.3, 1, 0.5 } } }, 1))
        tv.cue_off = tv.cue_off or fk.gfx.mesh(hull.build({ { "box", at = { 0, 0, 0 }, size = { 0.8, 0.5, 0.08 }, color = { 1, 0.6, 0.15 } } }, 1))
        for _, c in ipairs(require("dolls.jump_ship_interior").cues(layout, (walk.docked and chain.docked_hold(inside, "jump_ship") or inside.hold).space_station or 0)) do
          local p = chain.frame_point(frame, c[1], c[3], c[2])
          local at = chain.frame_matrix({ x = p[1], y = p[2], z = p[3], yaw = frame.yaw })
          fk.gfx.draw(tv.cue_stand, at, { roughness = 0.5, metalness = 0.4, indoor = true, slice = "local" })
          fk.gfx.draw(c[4] and tv.cue_on or tv.cue_off, at, { emission = { 3, 3, 3 }, emissive_colors = true, indoor = true, slice = "local" })
        end
      end
      if walk.lift then -- the lift's glass cabin round the Commander as it carries them
        local tv = game.tram_view
        tv.cabin = tv.cabin or fk.gfx.mesh(hull.build(require("tram").CABIN, 1))
        tv.cabin_glow = tv.cabin_glow or fk.gfx.mesh(hull.build(require("tram").CABIN_GLOW, 1))
        local at = chain.frame_matrix({ x = game.eye[1], y = game.eye[2] - interior.EYE, z = game.eye[3], yaw = frame.yaw })
        fk.gfx.draw(tv.cabin, at, { roughness = 0.4, metalness = 0.5, indoor = true, slice = "local" })
        fk.gfx.draw(tv.cabin_glow, at, { emission = { 2, 2, 2 }, emissive_colors = true, indoor = true, slice = "local" })
        if walk.lift.via or walk.lift.shaft then -- the express lift's glass shaft, 100 m at a time round the rider, a lit ring at each
          tv.shaft = tv.shaft or fk.gfx.mesh(hull.build(require("tram").SHAFT, 1))
          tv.shaft_glow = tv.shaft_glow or fk.gfx.mesh(hull.build(require("tram").SHAFT_GLOW, 1))
          for _, piece in ipairs(require("tram").shaft(chain.lift_path(chain.find(walk.doll), walk), game.eye)) do
            fk.gfx.draw(tv.shaft, piece, { roughness = 0.3, metalness = 0.6, indoor = true, slice = "local" })
            local open = walk.lift.shaft and piece[14] - frame.y < math.abs(interior.dock(walk.lift.of or "jump_ship").under) -- (a boarding lift: glass, up to the hull)
            if math.abs(piece[10]) > 0.09 and not open then -- (upright: closed in; the level way has its tunnel)
              tv.shaft_walls = tv.shaft_walls or fk.gfx.mesh(hull.build(require("tram").SHAFT_WALLS, 1))
              fk.gfx.draw(tv.shaft_walls, piece, { roughness = 0.6, metalness = 0.3, indoor = true, slice = "local" })
            end
            fk.gfx.draw(tv.shaft_glow, piece, { emission = { 3, 3, 3 }, emissive_colors = true, indoor = true, slice = "local" })
          end
        end
      end
      for _, slice in ipairs(layout.length > 400 and { "local", "planetary" } or { "local" }) do
        for _, e in ipairs(near) do
          local em = e.offset and mat4.multiply(m, mat4.translation(e.offset[1], e.offset[2], e.offset[3])) or m -- (rooms round their centres)
          fk.gfx.draw(e.mesh, em, { roughness = 0.7, metalness = 0.2, indoor = true, slice = slice, origin = e.offset })
          if e.glow then fk.gfx.draw(e.glow, em, { emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, indoor = true, slice = slice }) end
          for k, mesh in ipairs(e.blink or {}) do -- status lights and screens: two groups, each at its own pace
            local on = math.floor(feel.time * (k == 1 and 1.7 or 0.9) + k * 0.4) % 2 == 0 and 2.8 or 0.25
            if mesh then fk.gfx.draw(mesh, em, { emission = { on, on, on }, emissive_colors = true, indoor = true, slice = slice }) end
          end
        end
      end
    end
    if layout.seat then -- (the bridge is on the main deck)
      game.cockpit_eye = chain.frame_point(frame, layout.seat[1], cockpit.EYE, layout.seat[2])
      game.cockpit_yaw = frame.yaw
      game.cockpit_now = cockpit.draw(game.cockpits, dolls.by_id[kind], game.cockpit_eye, frame.yaw, true,
        inside.kind == kind and inside or nil, feel.time) -- (lit as a room: the cabin fill)
      game.officer_view = game.officer_view or {}
      require("people.aboard").frame(game.officer_view)
      require("people.aboard").bridge(game.officer_view, inside.kind == kind and inside or nil, game.cockpit_now, game.cockpit_eye,
        frame.yaw, feel.time, game.eye) -- (crews spec: the officers at their stations)
    end
    require("dialogue.crew").pointed = nil
    if walk and inside.kind == kind then -- (crews spec: life aboard, everyone where their day puts them)
      local people, boarded = require("people.aboard"), false
      for _, party in ipairs(thieves.state().parties or {}) do boarded = boarded or party.doll == inside.id end
      game.officer_view = game.officer_view or {}
      if not layout.seat then people.frame(game.officer_view) end
      people.update(game.officer_view, inside, require("crews").clock(), boarded)
      people.draw(game.officer_view, inside, layout, walk.x, walk.z, frame, feel.time, game.eye)
      require("dialogue.crew").pointed = people.pointed(game.officer_view, inside, layout, walk.x, walk.z) -- (talking: whom F reaches)
      if walk.ride or walk.lift then
        people.draw_riders(game.officer_view, inside, game.eye, frame.yaw, walk.lift and people.LIFT or people.CAR, feel.time, game.eye)
      end
    end
    if walk then -- the bridge's light over the seat, the lamps of the rooms near the Commander, the hangars' floodlights
      local lights = {}
      local styled, alarm = require("interior.style").of(kind) ~= nil, false
      for _, party in ipairs(thieves.state().parties or {}) do alarm = alarm or party.doll == inside.id end
      if layout.seat then -- the seat's lamp, and one over the middle of a bridge big enough to hold more
        lights[1] = { chain.frame_point(frame, 0, interior.HEIGHT - 0.3, layout.seat[2] - 1), 0, { 0.95, 0.97, 1 }, 4, 12, true }
        local c = dolls.by_id[kind].cockpit
        if c and c.depth > 8 then
          lights[2] = { chain.frame_point(frame, 0, c.height - 1.5, layout.seat[2] - c.depth * 0.45), 1, { 0.9, 0.92, 1 }, c.depth * 1.2, c.depth * 1.5 }
          if styled then -- the Makers' hall: soft, a lamp at each side to show its arches
            lights[2][3], lights[2][4] = { 0.92, 0.95, 1 }, c.depth * 0.5
            for side = -1, 1, 2 do -- (at their true distance: far from the bridge they give way to the rooms' lamps)
              local p = chain.frame_point(frame, side * (c.width / 2 - 2.5), c.height * 0.55, layout.seat[2] - c.depth * 0.5)
              local dx, dz = p[1] - game.eye[1], p[3] - game.eye[3]
              lights[#lights + 1] = { p, 2 + dx * dx + dz * dz, { 0.8, 0.9, 1 }, c.depth * 0.35, c.width * 0.7 }
            end
          end
        end
      end
      for i, r in ipairs(layout.rooms) do
        local cx, cz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
        if r.docked then -- a floodlight high in the hall, strong enough to light a doll kilometres away
          local p, span = chain.frame_point(frame, cx, (r.x1 - r.x0) * 0.6 - 1, cz), r.x1 - r.x0
          local dx, dz = p[1] - game.eye[1], p[3] - game.eye[3]
          local inside_hall = walk.x >= r.x0 and walk.x <= r.x1 and walk.z >= r.z0 and walk.z <= r.z1
          lights[#lights + 1] = { p, inside_hall and -1 or dx * dx + dz * dz, { 0.9, 0.95, 1 }, math.min(span * span * 0.15, 1e10), span * 1.5 } -- (in the hall: first; the engine caps intensity)
          if styled and span > 1000 then -- a berth's own floodlight by the ramp, set to reach the hull that hangs over it
            for _, f in ipairs(layout.fixtures) do
              if f[1] == "ramp" and f.kind == r.docked then
                local up = span * 0.002
                local q = chain.frame_point(frame, f[2], up, f[3])
                local qx, qz = q[1] - game.eye[1], q[3] - game.eye[3]
                lights[#lights + 1] = { q, qx * qx + qz * qz, { 0.95, 0.97, 1 }, 0.5 * up * up, up * 12 }
              end
            end
          end
        elseif interior.distance(r, walk.x, walk.z) <= interior.LOAD then
          for _, l in ipairs(interior.lights(layout, i)) do
            local p = chain.frame_point(frame, l[1], l[2], l[3])
            local dx, dy, dz = p[1] - game.eye[1], p[2] - game.eye[2], p[3] - game.eye[3]
            local d2, color, power = dx * dx + dy * dy + dz * dz, l[4], l[5]
            if styled then -- the lamps come up where the Commander is and rest elsewhere; boarders aboard: red, pulsing
              local L = require("interior.style").LAMPS -- (dim and warm)
              color = { color[1] * L.tint[1], color[2] * L.tint[2], color[3] * L.tint[3] }
              power = power * L.power * math.max(L.rest, math.min(1, 1.6 - math.sqrt(d2) / 9))
              if alarm then color, power = { 1, 0.16, 0.1 }, power * (0.55 + 0.45 * math.sin(feel.time * 5)) end
            end
            lights[#lights + 1] = { p, d2, color, power, l[6], l[7] }
          end
        end
        if r.docked and not walk.docked and (inside.hold[r.docked] or 0) > 0 then
          local def = dolls.by_id[r.docked]
          local at = chain.frame_point(frame, 0, interior.dock(r.docked).rise, cz)
          local m = chain.frame_matrix({ x = at[1], y = at[2], z = at[3], yaw = frame.yaw })
          local slices = def.size_m > 200 and { "local", "planetary" } or { "local" }
          game.docked = game.docked or {}
          local docked = game.docked[r.docked]
          if not docked then -- (folded, where it folds)
            if def.model then docked = require("dolls.rig").stowed(def)
            else
              local glow = hull.stowed(def, "glow")
              docked = { body = fk.gfx.mesh(hull.stowed(def)), lights = #glow.indices > 0 and fk.gfx.mesh(glow) }
            end
            game.docked[r.docked] = docked
          end
          for _, slice in ipairs(slices) do
            if def.bays then -- (what rides in its open bays is seen too: the Jump Ship's stations)
              if slice == "planetary" then chain.draw_hull(docked, def, m, chain.docked_hold(inside, r.docked)) end
            elseif docked.model then fk.gfx.draw(docked.model, m, { pose = docked.pose, indoor = true, slice = slice }) end
            if docked.body then
              fk.gfx.draw(docked.body, m, { roughness = def.roughness or 0.6, metalness = def.metalness or 0, indoor = true, slice = slice })
            end
            if docked.lights then
              fk.gfx.draw(docked.lights, m, { emission = { 2.5, 2.5, 2.5 }, emissive_colors = true, indoor = true, slice = slice })
            end
          end
        end
      end
      -- ambient drones (presentation): two in each drone bay and hangar, circling with a blinking light
      game.drone_mesh = game.drone_mesh or fk.gfx.mesh(hull.build({
        { "box", at = { 0, 0, 0 }, size = { 0.5, 0.18, 0.5 }, color = { 0.3, 0.32, 0.35 } },
        { "box", at = { 0.3, 0.05, 0 }, size = { 0.2, 0.04, 0.2 }, color = { 0.2, 0.2, 0.22 }, mirror = true } }, 1))
      for i, r in ipairs(layout.rooms) do
        if r.name == "drone bay" or r.docked then
          local cx, cz, span = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, math.min(3.5, (r.x1 - r.x0) * 0.3)
          for k = 0, 1 do
            local a = feel.time * (0.5 + 0.2 * k) + i + k * math.pi
            local p = chain.frame_point(frame, cx + math.cos(a) * span, 2.2 + 0.4 * k + math.sin(a * 3) * 0.15,
              (r.docked and r.z1 - 12 or cz) + math.sin(a) * span)
            local blink = math.floor(feel.time * 2 + k) % 2 == 0 and 2 or 0
            fk.gfx.draw(game.drone_mesh, mat4.translation(p[1], p[2], p[3]),
              { roughness = 0.4, metalness = 0.6, indoor = true, emission = { blink, blink * 0.2, blink * 0.1 } })
          end
        end
      end
      if (inside.hold.exosuit or 0) > 0 and not walk.docked then -- the Exosuit waiting in its cradle in the suit bay
        for _, r in ipairs(layout.rooms) do
          if r.type == "suit bay" and interior.distance(r, walk.x, walk.z) < interior.LOAD then
            if not game.bay_pose then
              game.bay_pose = fk.anim.pose(game.suit_model)
              local idle = anim.machine({ model = game.suit_model, start = "rest",
                states = { rest = { tree = anim.blend1d(game.suit_model, { { clip = "idle", at = 0 } }, "speed") } } })
              idle:update(0.5, { speed = 0 })
              idle:apply(game.bay_pose)
            end
            local p = chain.frame_point(frame, (r.x0 + r.x1) / 2 + r.side * ((r.x1 - r.x0) / 2 - 0.9), 0.21, (r.z0 + r.z1) / 2)
            local a = frame.yaw + math.atan(-r.side, 0)
            local c, sn = math.cos(a), math.sin(a)
            fk.gfx.draw(game.suit_model, { c, 0, -sn, 0, 0, 1, 0, 0, sn, 0, c, 0, p[1], p[2], p[3], 1 }, { pose = game.bay_pose, indoor = true })
          end
        end
      end
      if layout.concourse then -- Harbour: its crews walk the concourse and the corridor (crew.lua)
        game.crew = game.crew or {}
        require("crowds").draw(game.crew, game.suit_model, layout, function(x, y, z) return chain.frame_point(frame, x, y, z) end,
          frame.yaw, feel.time, dt)
        require("story.ending").draw(game.suit_model, function(x, y, z) return chain.frame_point(frame, x, y, z) end, frame.yaw,
          feel.time, game.crew.poses and game.crew.poses[1]) -- (the sibling: in the seat, or free)
      end
      if styled then -- life aboard: a service drone going up and down the corridor, steam off the engine room's pipes
        local z = 2 + (layout.rooms[1].z1 - 6) * (0.5 + 0.5 * math.sin(feel.time * 0.25)) -- (rooms[1]: the corridor)
        local p = chain.frame_point(frame, 0.75, 2.45 + math.sin(feel.time * 2.1) * 0.05, z)
        local blink = math.floor(feel.time * 2) % 2 == 0 and 2 or 0
        fk.gfx.draw(game.drone_mesh, mat4.translation(p[1], p[2], p[3]),
          { roughness = 0.4, metalness = 0.6, indoor = true, emission = { blink * 0.1, blink, blink * 0.3 } })
        for _, r in ipairs(layout.rooms) do
          if r.type == "engine room" and interior.distance(r, walk.x, walk.z) < 12 then
            local at = chain.frame_point(frame, r.door.x + r.side * 0.5, 4.0, r.z0 + 0.6)
            fk.gfx.emit({ count = 1, position = at, radius = 0.15, direction = { 0, -0.5, 0.3 }, spread = 0.5, speed_min = 0.2,
              speed_max = 0.6, life_min = 1.5, life_max = 3, size = 0.25, size_end = 0.9, color = { 0.85, 0.9, 1 }, alpha = 0.35,
              alpha_end = 0 })
          end
        end
      end
      table.sort(lights, function(a, b) return a[2] < b[2] end) -- the nearest first: the settings keep as many as they allow
      for i = 1, math.min(16, #lights) do -- (the nearest lamps that may cast shadows get them, as many as the settings allow)
        local l = lights[i]
        fk.gfx.light({ position = l[1], color = l[3], intensity = l[4], radius = l[5], shadow = l[6] })
      end
    end
  end
  local g0 = universe.ground() -- rivers and lakes (rivers-and-lakes spec): meshed once per world
  if game.waters_for ~= g0 then game.waters_for, game.water_mesh = g0, g0 and g0.waters and g0.surface:water_mesh() end
  if game.water_mesh then
    fk.gfx.draw(game.water_mesh, { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, -0.05, 0, 1 }, { roughness = 0.06, one_sided = true })
  end
  fk.gfx.wind({ direction = { 0.8, 0.35 }, strength = 1, time = feel.time })
  local g = universe.ground()
  if g and g.desc.ocean then fk.gfx.water({ centre = g.centre, radius = g.radius, time = feel.time, waves = 0.5 }) end
  scatter.draw(game.plants, universe.ground(), { inv_x, inv_y, inv_z })
  fk.audio.listener({ position = { inv_x, inv_y, inv_z }, right = { view[1], view[5], view[9] } })
  reverb.update(game.suit_position())
  if music.current == "discovery" and feel.time > game.discovery_until then music.play("surface", 6) end
  local danger = #thieves.state().parties > 0 -- the danger layer: hunted, or boarders aboard (at least 8 s at a time)
  for _, h in ipairs(sensors.hazards()) do danger = danger or (h.hunting and not h.dead) or false end
  if danger then
    game.danger_until = feel.time + 8
    if music.current ~= "danger" then music.play("danger", 2) end
  elseif music.current == "danger" and feel.time > (game.danger_until or 0) then
    music.play("surface", 6)
  end
  feel.draw()
  if title.active then return title.draw(w, h) end -- (the title alone over the world: no visor, no ship AI)
  ship_ai.draw(game.ai, feel.time, w, h)
  if game.view == "drone" then hud.drone(feel.time)
  elseif game.cockpit_now and not dialogue.open() then -- inside a doll: its screens instead of the visor (a menu covers them)
    game.screen_lines = select(2, cockpit.text(game.cockpit_now, game.cockpit_eye, chain.screens(), view, projection, w, h, UI.text, game.cockpit_yaw))
  else
    hud.visor({ yaw = game.helmet.yaw, speed = speed, turn_rate = game.helmet.turn_rate, vignette = comfort.current.vignette,
      scan = math.max(0, math.min(1, 1 - (body.scan_at - sim.tick) / SCAN_COOLDOWN)) })
  end
  if game.view == "helmet" and not chain.walking() then -- scan data drawn where it is (augmented reality), ageing
    local at = chain.current()
    local reach, shown, listed = dolls.by_id[at.kind].sensors.range, {}, 0
    local below = h - 60 -- labels keep above the hint and the ship AI's lines, and in a cockpit above its screens
    if game.cockpit_now then for _, l in ipairs(game.screen_lines or {}) do below = math.min(below, l[2] - 4) end end
    for _, c in ipairs(sensors.contacts(at.x, at.z)) do -- the nearest within the doll's own range, none overlapping
      if #shown >= 8 then break end
      if c.dist > reach and c.by ~= "natives" and c.kind ~= "raiders" then goto next end -- (what the natives told of, and raiders a doll sees coming, show however far)
      local x, y = cockpit.project({ c.x, chain.ground(c.x, c.z) + c.size * 0.5 + 1, c.z }, view, projection, w, h)
      local text = "[" .. sensors.label(c) .. "]"
      local free = x and x > 0 and x < w and y > 0 and y < below
      for _, r in ipairs(shown) do
        free = free and (math.abs(r[2] - y) >= 10 or math.abs(r[1] - x) >= (#text + r[3]) * 4)
      end
      local color = c.stale and UI.dim or UI.accent
      if free then
        shown[#shown + 1] = { x, y, #text }
        fk.gfx.text(math.floor(x - #text * 4), math.floor(y), text, color)
      end
      if chain.on_foot() and listed < 3 then -- the visor's list: the nearest three
        listed = listed + 1
        fk.gfx.text(8, 40 + listed * 10, sensors.label(c), color)
      end
      ::next::
    end
    for _, s in ipairs(thieves.stolen_list(at.x, at.z)) do -- a stolen doll's beacon, however far
      local d = s.doll
      local x, y = cockpit.project({ d.x, d.y + dolls.by_id[d.kind].size_m * 0.5, d.z }, view, projection, w, h)
      if x and x > 0 and x < w and y > 0 and y < h then
        local dist = s.dist >= 1000 and string.format("%.1f KM", s.dist / 1000) or string.format("%.0f M", s.dist)
        local text = "[STOLEN: " .. dolls.by_id[d.kind].name:upper() .. " " .. dist .. "]"
        fk.gfx.text(math.floor(x - #text * 4), math.floor(y), text, UI.danger)
      end
    end
  end
  local afoot = chain.walking()
  local way = game.view == "helmet" and afoot and game.walk_frame and not dialogue.open()
    and require("tram").waypoint(chain.walk_layout(), afoot, chain.walk_kind(), require("contracts").active())
  if way then -- the visor's pointer to what the journal asks for next (tram.lua): over it, or at the edge it lies past
    local dist = math.sqrt((way[1] - afoot.x) ^ 2 + (way[2] - afoot.z) ^ 2)
    local label = way[3] .. " " .. (dist >= 1000 and string.format("%.1f KM", dist / 1000) or string.format("%.0f M", dist))
    local p = chain.frame_point(game.walk_frame, way[1], 2.5, way[2])
    local x, y = cockpit.project(p, view, projection, w, h)
    if x and x > 0 and x < w and y > 20 and y < h - 60 then
      local text = "[" .. label .. "]"
      fk.gfx.text(math.floor(x - #text * 4), math.floor(y), text, UI.accent)
    else -- (off the visor: an arrow at the side it lies on)
      local right = view[1] * p[1] + view[5] * p[2] + view[9] * p[3] + view[13] > 0
      local text = right and (label .. " >") or ("< " .. label)
      fk.gfx.text(right and w - 8 - #text * 8 or 8, math.floor(h / 2), text, UI.accent)
    end
  end
  local readout = game.view == "helmet" and chain.ride_readout(afoot) -- (riding: how fast, how far to go)
  if readout then fk.gfx.text(math.floor(w / 2 - #readout * 4), 40, readout, UI.accent) end
  if game.view == "helmet" and afoot and game.walk_frame and chain.walk_kind() == "jump_ship" and not afoot.deck then
    local jsi = require("dolls.jump_ship_interior") -- the concourses' signs, their words on their boards
    for _, r in ipairs(chain.walk_layout().rooms) do
      if r.name:find(" concourse$") and interior.distance(r, afoot.x, afoot.z) < 150 then
        for _, sign in ipairs(jsi.signs(r)) do
          local x, y = cockpit.project(chain.frame_point(game.walk_frame, sign[1], sign[2], sign[3]), view, projection, w, h)
          if x and x > 0 and x < w and y > 0 and y < h - 60 then
            for k, line in ipairs(sign[4]) do fk.gfx.text(math.floor(x - #line * 4), math.floor(y - 10 + (k - 1) * 12), line, UI.text) end
          end
        end
      end
    end
  end
  if dialogue.draw(w, h) then require("dialogue.crew").draw_portraits(game.officer_view or {}, w, h) end
  local hint = game.view == "helmet" and not dialogue.open() and not transit.busy(game.transit) and chain.use_hint() -- what F does here (not under a talk)
  if hint then
    local text = S("hint.prefix") .. hint
    fk.gfx.text(math.floor(w / 2 - #text * 4), h - 48, text, UI.text)
  end
  if game.view == "helmet" then -- the Commander's needs (living.lua), over the hint
    for i, line in ipairs(living.warnings()) do
      fk.gfx.text(math.floor(w / 2 - #line * 4), h - 48 - i * 12, line, UI.warn)
    end
  end
  local life = survival.state()
  if game.view == "helmet" and chain.on_foot() then -- the suit's systems on the visor, red when low
    local low = math.min(life.oxygen, life.filter, life.power, life.integrity) < 0.25
    for i, line in ipairs(survival.lines()) do
      fk.gfx.text(8, 82 + i * 10, line, low and UI.danger or UI.accent) -- (under the contacts)
    end
    local e = environment.at(body.x, body.z)
    local warn = e.toxin > 0 and S(life.filter > 0 and "warn.filtering" or "warn.saturated")
      or not e.breathable and life.oxygen < 0.25 and S("warn.oxygen") or e.fire > 0 and S("warn.fire") or nil
    if warn then fk.gfx.text(math.floor(w / 2 - #warn * 4), 90, warn, UI.danger) end
  end
  if life.over then -- Legacy mode: the run has ended
    local codex = survival.codex()
    local lines = { S("end.dead"), S("end.codex", survival.codex_size(codex), codex.commanders), S("end.again") }
    for i, line in ipairs(lines) do fk.gfx.text(math.floor(w / 2 - #line * 4), math.floor(h / 2 - 20 + i * 14), line, UI.text) end
  end
  transit.overlay(game.transit, w, h, feel.time)
  if game.jump_fx then -- streaks racing out of the centre, then a flash that hides the arrival
    game.jump_fx = game.jump_fx + dt
    local k = game.jump_fx
    if k < 0.8 then
      for i = 1, 40 do
        local a, r = i * 2.399963, (i * 37 % 100) / 100
        local len = (k / 0.8) * (20 + r * 60)
        local x0, y0 = w / 2 + fk.math.cos(a) * (10 + r * w * k), h / 2 + fk.math.sin(a) * (10 + r * h * k)
        fk.gfx.rect(math.floor(x0), math.floor(y0), math.max(1, math.floor(math.abs(fk.math.cos(a)) * len)), 1, { 0.8, 0.9, 1, 0.8 })
      end
    end
    local flash = k < 0.5 and k / 0.5 or math.max(0, 1 - (k - 0.5) / 1.0)
    fk.gfx.rect(0, 0, w, h, { 0.9, 0.95, 1, flash })
    if k > 1.5 then game.jump_fx = nil end
  end
  if game.in_story() and not title.active and game.view == "helmet" then -- the journal: what to do next
    local line = contracts.objective()
    fk.gfx.text(math.floor(w / 2 - #line * 4), 26, line, UI.text)
    local quest = require("story.search").objective() -- the search for the sibling, under it
    if quest then fk.gfx.text(math.floor(w / 2 - #quest * 4), 37, quest, UI.accent) end
  end
  if sim.speed > 1 and not title.active then -- fast-forward: the speed; skipping: the view dimmed, and where to
    local to = chain.find(chain.current().auto or 0)
    local line = warp.skipping and S("warp.skip", to and dolls.by_id[to.kind].name:upper() or "?") or S("warp.speed", sim.speed)
    if warp.skipping then fk.gfx.rect(0, 0, w, h, { 0, 0, 0, 0.75 }) end
    fk.gfx.text(math.floor(w / 2 - #line * 4), warp.skipping and math.floor(h / 2) or 48, line, UI.accent)
  end
  if net.active() then -- co-op: who is in, or whom the game waits for
    local line = net.count() < net.PLAYERS and S("coop.waiting") or S("coop.player", net.me or 0,
      (net.me or 1) > 1 and (chain.pilot(net.me) and S("coop.copilot", chain.pilot(net.me).kind:upper():gsub("_", " ")) or S("coop.choose")) or S("coop.commander"))
    fk.gfx.text(math.floor(w / 2 - #line * 4), 14, line, UI.accent)
  end
  if actions.pressed("perf") then game.perf = not game.perf end
  if game.perf then -- frame time (smoothed), frames a second, and what the frame drew
    game.frame_ms = (game.frame_ms or dt * 1000) * 0.95 + dt * 1000 * 0.05
    local draws, triangles = fk.gfx.stats()
    local lines = { string.format("%.1f MS  %d FPS", game.frame_ms, math.floor(1000 / math.max(game.frame_ms, 0.01) + 0.5)),
      string.format("%d DRAWS  %dK TRIS", draws, triangles // 1000), string.format("%d X %d", w, h) }
    for i, line in ipairs(lines) do fk.gfx.text(w - #line * 8 - 8, 30 + i * 10, line, UI.good) end
  end
  if game.view == "helmet" and not dialogue.open() and not menu.open and not navmap.open and not help.open and not title.active then
    panels.draw(w, h, game.helmet.yaw) -- the status, the contract, the minimap and the keys (panels.lua)
  end
  help.draw(w, h, game.in_story() and contracts.objective() or nil)
  navmap.draw(feel.time)
  touch_view.draw(actions.touch_controls())
  if game.toast then
    local a = game.toast.fade:update(dt)
    fk.gfx.text(math.floor(w / 2 - #game.toast.text * 4), 34, game.toast.text, { UI.text[1], UI.text[2], UI.text[3], a })
    if game.toast.fade:done() then game.toast = nil end
  end
  menu.draw(game.graphics, dt)
  title.draw(w, h)
end

-- Fukuruma game entry point. The engine calls init() once; then every frame input(), the due tick()s
-- (fixed 60 Hz) and draw(alpha, dt).

return game

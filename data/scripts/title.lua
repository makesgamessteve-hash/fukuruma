-- The title screen (story-start spec): shown when a player starts the game (fk.story), over Harbour's concourse.
-- Continue a saved game, or start a new one: whom the Commander is looking for (a sister, Mira, or a brother,
-- Castor), what happens when the suit fails (a clone wakes, or the run ends), and then a new universe. Choices are the
-- numbers 1 to 4 (the talk's choice buttons). Presentation: it holds the simulation still while it is open.
local sim = require("fk.sim")
local S = require("strings").t

local title = { active = false }

-- The steps: {text, options = {{label, go = next step, set = {field = value}, act = "continue" | "start"}}}.
local function steps(has_save)
  local first = { { S("title.new"), go = "sibling" } }
  if has_save then table.insert(first, 1, { S("title.continue"), act = "continue" }) end
  return {
    main = { text = S("title.tagline"), options = first },
    sibling = { text = S("title.sibling"), options = { { S("title.mira"), go = "death", set = { sibling = "mira" } },
      { S("title.castor"), go = "death", set = { sibling = "castor" } } } },
    death = { text = S("title.death"), options = { { S("title.clone"), act = "start", set = { death = "clone" } },
      { S("title.legacy"), act = "start", set = { death = "legacy" } } } },
  }
end

-- Opens the title. has_save: whether there is a game to continue; seed: the new universe's seed for a new game.
function title.open(has_save, seed)
  title.active, title.step, title.steps, title.choice = true, "main", steps(has_save), { seed = seed }
  title.held = sim.gate
  sim.gate = function() return false end -- (the world waits behind the title)
end

function title.close()
  title.active, sim.gate = false, title.held
  title.held = nil
end

-- Takes option n (1..4) of the current step. game: {load(), new_game(o)}. Returns what was done: nil, "continue" or
-- "start".
function title.choose(n, game)
  local option = title.active and title.steps[title.step].options[n]
  if not option then return nil end
  for k, v in pairs(option.set or {}) do title.choice[k] = v end
  if option.go then title.step = option.go end
  if option.act == "continue" then
    title.close()
    game.load()
  elseif option.act == "start" then
    title.close()
    game.new_game(title.choice)
  end
  return option.act
end

-- The lines to show: the name, the step's text, its numbered options.
function title.lines()
  local step = title.steps[title.step]
  local out = { S("title.name"), S("title.subtitle"), "", step.text, "" }
  for i, o in ipairs(step.options) do out[#out + 1] = i .. ": " .. o[1] end
  return out
end

function title.draw(w, h)
  if not title.active then return false end
  local ui = require("fk.ui")
  local lines = title.lines()
  local y = math.floor(h / 2 - #lines * 7)
  local wide = 0
  for _, line in ipairs(lines) do wide = math.max(wide, #line) end
  ui.panel(math.floor(w / 2 - (wide + 4) * 4), y - 10, (wide + 4) * 8, #lines * 14 + 14)
  for i, line in ipairs(lines) do
    local color = i == 1 and ui.COLORS.text or i == 2 and ui.COLORS.accent or ui.COLORS.dim
    fk.gfx.text(math.floor(w / 2 - #line * 4), y + (i - 1) * 14, line, color)
  end
  return true
end

return title

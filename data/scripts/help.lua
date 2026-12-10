-- The help screen (hud-and-help spec): F1 (or the HELP touch button) opens it over the game; pages on the goal, the
-- chain of dolls, on foot, needs and money, and the keys, each naming the keys as they are bound now, and under every
-- page what the journal asks for next. Left and right (or F1 again) turn the pages; Escape or F1 on the last closes it.
-- Presentation only: the simulation runs on underneath.
local ui = require("fk.ui")
local S = require("strings").t

local help = { open = false, page = 1, PAGES = 5 }
local C = ui.COLORS
local was = {}

-- A page's text with each {action} as the key it is on now.
function help.text(page)
  local key = require("panels").key
  return (S("help.page" .. page):gsub("{([%w_+]+)}", function(a) return key(a) end))
end

function help.toggle()
  help.open, help.page = not help.open, 1
  return help.open
end

-- The keys while it is open: true when it took them (the game then ignores them).
function help.update(pressed_help, pressed_menu)
  if not help.open then return false end
  local function edge(k)
    local now = fk.input.key(k)
    local hit = now and not was[k]
    was[k] = now
    return hit
  end
  local left, right = edge("Left"), edge("Right")
  if pressed_menu or (pressed_help and help.page == help.PAGES) then help.open = false
  elseif pressed_help or right then help.page = math.min(help.PAGES, help.page + 1)
  elseif left then help.page = math.max(1, help.page - 1) end
  return true
end

-- Wraps text to n characters a line, paragraph by paragraph.
local function wrap(text, n)
  local out = {}
  for para in (text .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      if #line + #word + 1 > n and #line > 0 then out[#out + 1] = line line = word
      else line = #line > 0 and line .. " " .. word or word end
    end
    out[#out + 1] = line
  end
  return out
end

-- Draws the open page on a w x h screen; now: the journal's line.
function help.draw(w, h, now)
  if not help.open then return end
  local pw, ph = math.min(w - 16, 440), h - 24
  local x, y = math.floor((w - pw) / 2), 12
  ui.panel(x, y, pw, ph, 0.92)
  local title = S("help.title" .. help.page)
  fk.gfx.text(x + 8, y + 6, title, C.accent)
  local count = S("help.count", help.page, help.PAGES)
  fk.gfx.text(x + pw - 8 - #count * 8, y + 6, count, C.dim)
  local lines = wrap(help.text(help.page), math.floor((pw - 16) / 8))
  for i, line in ipairs(lines) do
    if 20 + i * 10 > ph - 40 then break end
    fk.gfx.text(x + 8, y + 10 + i * 10, line, C.text)
  end
  if now then
    for i, line in ipairs(wrap(S("help.now", now), math.floor((pw - 16) / 8))) do
      if i > 2 then break end
      fk.gfx.text(x + 8, y + ph - 36 + (i - 1) * 10, line, C.good)
    end
  end
  local foot = S("help.keys")
  fk.gfx.text(math.floor(w / 2 - #foot * 4), y + ph - 12, foot, C.dim)
end

return help

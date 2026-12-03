-- interior-transit spec, choosing a stop: F at a stop of a line with more than two stops asks where to; the tram goes
-- straight there (the keel line's seven stops, a gallery's concourse, station collar and end lounge). A menu: the
-- dialogue's open talk {tree = "tram", node, line, from, page}, simulation state.
local chain = require("chain")
local interior = require("interior")
local S = require("strings").t

local PAGE = 3 -- (four keys: three stops and "more" when they do not fit)

-- The open menu's line's stops other than the one it was opened at, in line order.
local function others(open)
  local w = chain.walking()
  local out = {}
  for _, f in ipairs(interior.line_stops(chain.walk_layout(w), { line = open.line })) do
    if f.stop ~= open.from then out[#out + 1] = f end
  end
  return out
end

local function from(open)
  for _, f in ipairs(interior.line_stops(chain.walk_layout(chain.walking()), { line = open.line })) do
    if f.stop == open.from then return f end
  end
end

return { nodes = { stops = {
  text = function() return S("tram.where") end,
  options = function(open)
    local list, out = others(open), {}
    local fits = #list <= 3
    local page = open.page or 0
    local first = fits and 1 or page * PAGE + 1
    for i = first, fits and #list or math.min(#list, first + PAGE - 1) do
      local to = list[i]
      out[#out + 1] = { (to.stop:gsub("^%l", string.upper)), act = function(o) if chain.walking() then chain.ride(from(o), to) end end }
    end
    if not fits and first + PAGE <= #list then
      out[#out + 1] = { S("tram.more"), go = "stops", act = function(o) o.page = page + 1 end }
    else out[#out + 1] = { S("tram.stay") } end
    return out
  end,
} } }

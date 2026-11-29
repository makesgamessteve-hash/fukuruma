-- The look's palette roles and lift (visual-style spec: every family on the palette).
local look = require("look")

return {
  ["lift floors dark colours and keeps their hue"] = function()
    local c = look.lift({ 0.2, 0.1, 0 })
    assert(math.abs(c[3] - look.FLOOR) < 1e-9, "the darkest channel reaches the floor")
    assert(c[1] > c[2] and c[2] > c[3], "the order of the channels (the hue) is kept")
    local w = look.lift({ 1, 1, 1 })
    assert(w[1] == 1 and w[2] == 1 and w[3] == 1, "white stays white")
    assert(look.lift({ 0, 0, 0 }, 0.5)[1] == 0.5, "a floor of its own")
  end,
  ["roles are no darker than the trim, except glass and danger"] = function()
    local function lum(c) return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3] end
    for _, name in ipairs({ "HULL", "PANEL", "TRIM", "STONE", "STONE_DARK", "HOSTILE" }) do
      assert(lum(look[name]) >= lum(look.TRIM) - 1e-9, name .. " is at least as light as the trim")
    end
  end,
}

## 1. Engine

- [x] 1.1 `app.c`: run `fk.sim.speed` ticks per tick due, with a 12 ms budget in windowed runs; `fk.sim.speed = 1` in `sim.lua`

## 2. Game

- [x] 2.1 `warp.lua`: levels, skip, when it is allowed, back to 1× on events and new warnings; keys, touch buttons, HUD line, dimmed view, feedback bundle, strings
- [x] 2.2 Lua test: levels, allowed only on autopilot and alone, drops on events and warnings, skip
- [x] 2.3 Scenario `fast_forward.lua`: an autopilot leg at 4× arrives in a quarter of the frames, then skip; golden of the HUD

## 3. Proof

- [x] 3.1 `tools/qa.sh fast_forward`
- [x] 3.2 Push, CI green, archive

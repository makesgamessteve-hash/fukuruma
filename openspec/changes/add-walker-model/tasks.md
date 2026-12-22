## 1. Model

- [x] 1.1 CAD sources in `tools/models/walker/`, converter `tools/models/make_walker.py`, `data/models/walker.glb`, credits
- [x] 1.2 Leg joint limits widened to -65..-10 (hip) and 0..52 degrees (knee); the walk's extreme poses checked for clashes

## 2. Game

- [x] 2.1 `dolls/walker_rig.lua`: gait, leg solver, hull height
- [x] 2.2 `model` and `feet` on the Walker; drawn by `chain.draw` and in the Land Explorer's hangar

## 3. Tests

- [x] 3.1 `tests/lua/walker_rig_test.lua`, scenario `tests/game/walker_model.lua` with goldens
- [x] 3.2 Goldens that show the Walker regolded on purpose, and the state hashes that include its leg columns
- [x] 3.3 `menu_palette` golden refreshed (the HELP button had left it at the limit)

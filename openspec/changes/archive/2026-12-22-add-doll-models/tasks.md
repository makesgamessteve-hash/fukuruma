## 1. Models

- [x] 1.1 CAD of the seven dolls, sources in `tools/models/<doll>/`
- [x] 1.2 `make_dolls.py`: triangles cut to a budget, textures, lights, bones; the station's plainer model; credits

## 2. Game

- [x] 2.1 Engine: culled models, `pose:scale` per axis, with tests
- [x] 2.2 `dolls/rig.lua` for any legged or folding doll
- [x] 2.3 Drawn in the world, in hangars, racks and at Harbour

## 3. Verification

- [x] 3.1 `tests/lua/rig_test.lua`: size, feet, joints, folding, bays
- [x] 3.2 Scenario `tests/game/doll_models.lua`: every doll from its drone; goldens refreshed on purpose
- [x] 3.3 Triangles within the budget; `tools/qa.sh`; push, CI, archive

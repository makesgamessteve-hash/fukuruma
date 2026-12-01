## 1. People

- [ ] 1.1 `people/face.lua`, `people/body.lua`: parameters from a seed; figures from hull parts, rigidly skinned
- [ ] 1.2 Uniforms by doll and role; portraits (24 × 24 from HUD rectangles)
- [ ] 1.3 Procedural animation: stand, walk, sit, type, look, talk
- [ ] 1.4 `tests/game/faces.lua`: a line-up of officers; a test that faces are varied and the same for the same seed

## 2. Rosters

- [ ] 2.1 `crews.lua`: rosters in the simulation, made with their doll; old saves get theirs; co-op safe
- [ ] 2.2 `crews/<doll>.lua`: the 34 written officers (roles, names, looks, bonuses)
- [ ] 2.3 Generated officers for later stations (name tables, archetypes)
- [ ] 2.4 Bonuses wired to their factors (new hooks where missing), composed with research and modules

## 3. Bridges

- [ ] 3.1 Officer stations in every cockpit (`crew` lists); cabins enlarged where needed
- [ ] 3.2 The Crown: moved to the tower's aft edge, 80 m across, the dais, the horseshoe of stations, the star map,
  the observation floor, the dome's glints; the seat, the lift and the tests that follow

## 4. Life aboard

- [ ] 4.1 Watches and each officer's day
- [ ] 4.2 Hands in the rooms by the hour (presentation)
- [ ] 4.3 Reactions: looking at the Commander, boarders, docking, landing, jumps

## 5. Talking

- [ ] 5.1 `dialogue/crew.lua`: report, small talk, threads, carry on; hands' lines
- [ ] 5.2 Officers report events in the ship AI's place, with their portraits
- [ ] 5.3 The journal's crew page

## 6. Writing

- [ ] 6.1 The 34 officers: greeting, reports, small talk, threads
- [ ] 6.2 The twelve archetypes' lines and thread templates

## 7. Proving

- [ ] 7.1 Lua tests: rosters, determinism, bonuses, watches, dialogue, reports, saves
- [ ] 7.2 Scenarios: every bridge with its crew, the Crown looking down the ship, a galley at dinner, a talk; budgets
- [ ] 7.3 CONCEPT decision 26 (amends 7 and 15), the implementation plan, BALANCE
- [ ] 7.4 QA, push, CI green, archive

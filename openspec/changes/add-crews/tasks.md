## 1. People

- [x] 1.1 `data/people/`: the MakeHuman CC0 base mesh, the chosen targets and the rig, reduced; `CREDITS.md`
- [x] 1.1b `people/look.lua`, `people/figure.lua`, `assets/human.c`: looks from a seed; morphs cached per look (about
  10 ms each, no job needed); adults at 1.77 m, children by age; three levels of detail
- [x] 1.2 Style C uniforms (muted working colours, collar and cuff trims, rolled sleeves, belts, headsets); children's
  clothes; portraits rendered in software from the head at 48 × 48, 32 colours, cached
- [x] 1.3 Procedural animation (`people/pose.lua`): stand, walk, sit, type, look, talk
- [x] 1.4 `tests/game/faces.lua`: a line-up of officers; a test that faces are varied and the same for the same seed

## 2. Rosters

- [x] 2.1 `crews.lua`: rosters in the simulation, made with their doll; old saves get theirs; co-op safe
- [x] 2.2 `crews/<doll>.lua`: the 34 written officers (roles, names, looks, bonuses)
- [x] 2.3 Generated officers for later stations (name tables, archetypes)
- [x] 2.3b `crews.person(doll, i)` and `crews.where(doll, i, t)`: everyone else, pure from the seed; sparse saved
  changes; crew sizes and families per doll
- [x] 2.4 Bonuses wired to their factors through `bonus.lua`, composed with research and modules

## 3. Bridges

- [x] 3.1 Officer stations in every cockpit (`dolls/bridges.lua` returns them; `people/aboard.lua` draws the officers);
  the Drop Ship's cabin enlarged
- [x] 3.2 The Crown: moved to the tower's aft edge, 80 m across, the dais, the horseshoe of stations, the star map,
  the observation floor, the dome's glints; the seat, the lift and the tests that follow

## 4. Life aboard

- [ ] 4.1 Watches and each officer's day
- [ ] 4.2 Everyone's day: those whose day puts them in a loaded room, a keel car or a lift are drawn; budget of 30
- [ ] 4.2b Places aboard: cabins and family cabins, messes, bars, gyms, courts, pools, parks, cinemas, schools,
  playgrounds, markets, per doll (design §6b); the Jump Ship's districts as towns
- [ ] 4.3 Reactions: looking at the Commander, boarders, docking, landing, jumps

## 5. Talking

- [ ] 5.1 `dialogue/crew.lua`: report, small talk, threads, carry on; anyone else's name, job and line
- [ ] 5.2 Officers report events in the ship AI's place, with their portraits
- [ ] 5.3 The journal's crew page

## 6. Writing

- [ ] 6.1 The 34 officers: greeting, reports, small talk, threads
- [ ] 6.2 The twelve archetypes' lines and thread templates

## 7. Proving

- [ ] 7.1 Lua tests: rosters, determinism, bonuses, watches, dialogue, reports, saves
- [ ] 7.2 Scenarios: every bridge with its crew, the Crown looking down the ship, a mess at dinner, a bar at night, a
  school morning, a crowded keel car, a talk; budgets; a walk of the whole Jump Ship at several hours
- [ ] 7.3 CONCEPT decision 26 (amends 7 and 15), the implementation plan, BALANCE
- [ ] 7.4 QA, push, CI green, archive

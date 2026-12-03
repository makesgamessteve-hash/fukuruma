## 1. One currency

- [x] 1.1 `economy.lua`: markets in credits; the exchange and currencies removed; a save's wallet into credits
- [x] 1.2 Tests: `progression_test` (market, wallet), `tests/game/progression.lua`

## 2. No grime

- [x] 2.1 `living.lua`: grime, the wash and its warning removed; `rooms.lua`: the bath without a fixture
- [x] 2.2 The wash sound (`data/sounds/wash.ogg`, its credit, the audio tool's entries), strings and feedback bundle removed
- [x] 2.3 Tests: `living_test`, `tests/game/living.lua`

## 3. One workshop list

- [x] 3.1 `economy.WORKSHOP`: suit items, doll modules and outpost modules in one list, paged by seven
- [x] 3.2 `docs/MODDING.md`; tests: `progression_test`, `tests/game/progression.lua`

## 4. One upkeep meter

- [x] 4.1 `living.lua`: the air plant merged into wear; life support without a fixture; screens and the engineer's report
- [x] 4.2 Tests: `living_test`, `progression_test` (scrubbers), `balance_test`

## 5. Docs, tests, CI and deployment

- [x] 5.1 `docs/CONCEPT.md`, `docs/BALANCE.md`, `docs/IMPLEMENTATION_PLAN.md` (a note where it named the cut systems)
- [ ] 5.2 Goldens regenerated on purpose (cockpit screens, menus); `tools/qa.sh progression living cockpits` (the cockpit and living shots did not change: the upkeep screen and the bath have no text in view)
- [ ] 5.3 Push, CI green on every target and the Pages deployment, archive

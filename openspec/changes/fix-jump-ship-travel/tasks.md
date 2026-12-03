## 1. Choosing a stop

- [x] 1.1 `interior.line_stops`; `chain.ride`; the "tram" menu (`dialogue/tram.lua`); the hint "TAKE THE TRAM"
- [x] 1.2 Tests: `interior_test`, `jump_ship_interior_test`, `hangars`, `keel_line`; the bot takes the next stop

## 2. The racks seen

- [x] 2.1 The dolls in open bays drawn one by one (`chain.draw_hull`)
- [x] 2.2 A seated doll pulls the far slice in (`chain.draw`)
- [x] 2.3 `keel_drone_racks`; `keel_crown_balcony` regenerated

## 3. The teleport menu

- [x] 3.1 `teleport.lua` (F2), keys 5 to 9 for long menus
- [x] 3.2 `tests/lua/teleport_test.lua`; `keel_teleport_menu`

## 4. Tests, CI and deployment

- [ ] 4.1 `tools/qa.sh keel_line hangars`, push, CI green on every target and the Pages deployment, archive

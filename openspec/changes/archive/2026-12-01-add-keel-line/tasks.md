## 1. Engine and frames

- [x] 1.1 `cull = true` draw option (G-buffer pass), Lua binding; `tests/game/hull_inside.lua`
- [x] 1.2 Hull winding test for every doll's hull parts; fix any inward-wound builders
- [x] 1.3 Hull-true interiors: `def.interior` (a module with `deck(n)`), `layout.hull_true` and each deck's `level`; `chain.interior_frame` from the doll's origin
- [x] 1.4 `chain.draw` draws the walked hull-true doll with back faces culled (its stowed dolls as before)

## 2. Hull

- [x] 2.1 Window bands on the cradle frames (two rows on each face); lit window strips along the spine; tower raised
  2 km with the Crown's plinth and glass dome; the sensor spire moved behind the Crown
- [x] 2.2 The seat moved into the Crown (`seat_within`: seated, the hull is drawn culled from within); the cockpit and
  bridge parts are placed on the dais with the Crown's room (3.6)

## 3. Layout (`dolls/jump_ship_interior.lua`)

- [x] 3.1 The keel deck: the keel tube, seven stops with concourses (skylights, floor windows) and lift lobbies
- [x] 3.2 Rack galleries at Frames 1–5, end lounges, glazed roof, floor and rack-side wall
- [x] 3.3 Collars and twenty clamp platforms (status screen, ramp into the folded station, empty cradle when deployed)
- [x] 3.4 District decks 2–4 per stop from the themes; windows into the racks
- [x] 3.5 The Drop Ship hangar at the bow, the entry ramp and spawn
- [x] 3.6 The Crown: round free space, 48-segment glass wall, dome, dais
- [x] 3.7 Floor and ceiling windows in room meshes (openings with a lit mullion grid)

## 4. Getting around

- [x] 4.1 Rides with a line, a profile (acceleration, top speed) and stops; the keel line and the gallery trams
- [x] 4.2 Lifts as vertical rides (district, clamp and Crown lifts)
- [x] 4.3 The keel car, the gallery cars and the lift cabins drawn (presentation)
- [x] 4.4 Feedback bundles for rides, lifts and collars

## 5. Systems

- [x] 5.1 Boarding parties' route in the hull-true layout
- [x] 5.2 The visor's pointer and journal lines to the Crown and to the collars
- [x] 5.3 The deploy cue at the collars
- [x] 5.4 Saved games inside the old Jump Ship layout moved to the Bow spawn

## 6. Tests and docs

- [x] 6.1 `tests/lua/jump_ship_interior_test.lua`:
  - every room lies inside the hull;
  - every place can be reached from the spawn (decks, rides, lifts);
  - the collars match the bays;
  - ride times are as designed;
  - rides are deterministic.
- [x] 6.2 `tests/game/keel_line.lua`: the keel car at speed, an end lounge, a collar, the Crown looking ahead, the Drop
  Ship's hangar, the crew deck (the Bow, the Crown looking aft, a gallery, a platform and boarding a station: the
  hangars scenario's route; frame budgets: `tests/game/budgets.lua`)
- [x] 6.3 Existing scenarios brought to the new layout (decks, hangars, cockpits, civilisations, travel, story_start);
  goldens re-recorded on purpose
- [x] 6.4 CONCEPT decision 25 and the implementation plan; coverage ≥ 95 %
- [x] 6.5 Milestone QA, push, CI green, archive

# Proposal

## Why

The owner compared the seven dolls side by side and saw that they do not nest: a 31 km Space Station could not fit
in the 144 km Jump Ship more than a few times, the Jump Ship should carry about twenty (one per world it may survey
in a system), and the 12 km Drop Ship did not fit inside the station at all. They asked for a combination of folding
stations and a bigger carrier, one Drop Ship per station, and twenty stations aboard (decision 22).

## What Changes

- **Jump Ship: a 220 km carrier.** Twenty Space Stations ride folded in four open racks of five round a cross-shaped
  keel, inside cradle frames; the Drop Ship rides in a bow hangar under the bridge; the jump ring and engines are at
  the stern. It carries `space_station = 20, drop_ship = 1`.
- **Space Station: folding, with a hangar drum.** A spindle through an 18 km drum that holds its one Drop Ship. The
  habitat rings, their spokes and the command arm are marked `fold`; folded, they come in to 75 % for the jump.
- **Bays as data.** A doll def may list `bays[kind] = {size, turn, at, shown}` in hull units and `folded`.
  `hull.stowed` builds a doll folded (and turned to lie along its carrier). Docked dolls in hangars are drawn folded.
- **Drawing.** Open racks show the stowed stations (one instanced draw, as many as the hold); a deployed station
  eases out folded and then unfolds over 6 s (presentation only).
- **Physical-fit test.** Each carried doll's stowed hull must fit its bay box on every axis, the bays must not
  overlap and must hold the count; carried dolls without a bay must fit inside the carrier's box.
- The Harbour berth's floodlight is capped at the engine's intensity limit (its hall grew with the Jump Ship).

## Impact

- `data/scripts/dolls/{jump_ship,space_station,hull}.lua`, `chain.lua`, `main.lua`, `interior.lua` (17 decks).
- Tests: `tests/lua/doll_nesting_test.lua` (new), chain and living tests; state hashes and the goldens that show the
  Jump Ship, the station, the Makers' wreck and the city ruin re-recorded on purpose.
- `docs/CONCEPT.md` sizes and decision 22.

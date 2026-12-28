# The Drop Ship opens at its belt

## Why

The Continental Explorer fits the Drop Ship's hold, but it is almost twice as wide as the hangar doors: it could not get in
or out, and it simply slid through the hull when it was deployed.

## What Changes

- The Drop Ship's model is split at its armoured belt. The upper half is a lid that hovers up 8 km on a lit lift ring; the
  engines, their arms and the bridge stay on the lower hull. The upper halves of the flank doors lift with it.
- A Continental Explorer that is deployed rises with the lid, leaves over the engines and settles in its place, and the lid
  shuts. Taken aboard, it is seen to come back the same way.
- Presentation only: the simulation still moves the doll at once.

## Impact

- `tools/models/drop_ship/`, `tools/models/make_dolls.py` (the clip "open"; the hold is checked at 3,390 m),
  `data/models/drop_ship.glb`, `data/scripts/chain.lua`, `data/scripts/dolls/rig.lua`, `data/scripts/dolls/drop_ship.lua`
- The "recall" event also says which doll took the other in (`into`) and how it was turned (`yaw`).

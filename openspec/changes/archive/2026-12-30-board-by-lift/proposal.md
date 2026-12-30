## Why

Playtest: Harbour's tram ended in a room with a ramp that led nowhere, and using it put the Commander somewhere else at
once. The Jump Ship was docked half sunk in the hall's floor with the tram stop inside its bow, so the "room" was the
inside of its hull; every other hangar's ramp ended in mid-air too. Aboard the docked Jump Ship its racks looked empty.
There is to be no teleportation: ways are crossed on foot or by something that carries the Commander.

## What Changes

- Docked dolls stand on their hangar's floor. A boarding lift under each goes up into its hull: a visible ride with the
  hall and the doll in view, instead of the ramps.
- Aboard the docked Jump Ship its stations are seen in their racks, and the hall round the ship.
- Changing dolls (B, N, P, the suit bay) is seen as a shuttle's flight from one seat to the other in story games; the
  teleport network becomes the shuttle.
- Models docked in a hangar keep their own paint (they were drawn with the rooms' wall patterns).

## Impact

- `interior.lua`, `chain.lua`, `main.lua`, `transit.lua` (new), `gbuffer.glsl`, the dolls' `dock`, `strings/en.lua`
- The F2 menu for testing still jumps; the board and teleport commands still act at once in the simulation.

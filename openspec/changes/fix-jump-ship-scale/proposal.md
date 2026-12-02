# Proposal

## Why

The owner played the new Jump Ship (2026-12-02) and found it hard to read:
- Surfaces flicker, some where two planes lie in the same place.
- The express lift to the bridge seems to go into the wall, and neither the lift nor the ramp up to the ship can be
  seen.
- With so little structure, the player loses their sense of where they are and how fast they move.

The owner asked whether this can be fixed without changing the scale, because the game is about these big scales. It
can:
- **Depth precision** is set by the engine's depth slices (a 24-bit buffer shared out in fixed parts). The far slice
  resolves about 0.1 m at 10 km and 10 m at 100 km; the local slice about 7 cm at 200 m.
- **Vertex precision:** hull-true rooms store their vertices in the hull's own frame, up to 100 km from its centre,
  where a 32-bit float is exact only to about 8 mm.
- **Lifts and ramps:** on the Jump Ship's hand-built decks they are only use points, with nothing drawn.
- **Structure:** the long halls and galleries have little near the eye, so speed has nothing to be read against.

The owner also asked, while this is done:
- to put the Crown on the bridge tower, raised so the length of the ship lies below it rather than the dorsal
  plates above it;
- to size the seat and the instruments of every cockpit for the player's own scale (they were made for the 3.6 m
  Exosuit and are now too big).

## What Changes

- **Phase 1, precision:**
  - room meshes, streamed chunks and kilometre-long rails are built round their own centre;
  - their offset is carried in the draw matrix (in double precision until the floating origin is taken out), so
    vertices stay small numbers.
- **Phase 2, depth:**
  - the engine divides the local and planetary slices into geometric sub-slices, each with its own near and far
    planes and its own part of the depth buffer;
  - a draw goes into each sub-slice its bounding sphere reaches;
  - the Lua API is unchanged;
  - places where two surfaces genuinely lie in the same plane are taken apart.
- **Phase 3, the Crown on the bridge tower; lifts and ramps:**
  - the bow tower rises above the dorsal plates, the Crown on its top, so from the balcony the ship lies below;
  - lift cars, doors and shafts and the Drop Ship's ramp are drawn on the Jump Ship's decks;
  - the express lift rides in a glass shaft with height marks passing, clear of every wall.
- **Phase 4, structure:**
  - ribs and lamps every 25 to 50 m along the keel line and the galleries;
  - big frame signs with the distance to the Bow;
  - a colour for each frame;
  - a speed and distance readout while riding;
  - landmarks in the concourses.
- **Phase 5, human-scale cockpits:** the seat, its eye height and every instrument sized for a person (1.77 m), in
  every doll.

## Impact

- **Engine:** `gfx/frame.h`, `gfx/frame.c`, `gfx/gl_pipeline.c` (sub-slices, routing by bounds) and
  `data/shaders/common.glsl` (any number of slices).
- **Lua:** `interior.lua` (local origins), `tram.lua`, `main.lua` (drawing rooms and rails with their offsets).
- **The Jump Ship:** `dolls/jump_ship.lua` (the tower and the Crown), `dolls/jump_ship_interior.lua` (lifts, ramps,
  structure, signs).
- **Cockpits:** `dolls/cockpit.lua`, `dolls/bridges.lua`, `dolls/instruments.lua` (human scale).
- **Goldens:** those of the Jump Ship, the cockpits and many far views change on purpose.

# Proposal

## Why

The owner's review (2026-11-28): outside, the game looks good; inside the dolls it looks like a test level. Every room
is the same grey box with a few blocks in it; corridors are bare; nothing moves; nothing is personal. The owner chose
the direction: **human fittings in a Maker shell** (the story: people found the dolls and moved in), with all of
materials, detail, windows, big spaces, motion, paintings, keepsakes and murals. A sample first: the Walker.

## What Changes

- **A style per doll** (`interior/style.lua`), taken by a doll whose definition has `style = {livery}`. The Walker
  was the sample; the owner approved it (2026-11-28) with three adjustments, now made: more of the Makers' shell (the
  cladding is a wainscot, the ceilings are shell), more clutter, and dimmer, warmer lamps. All six dolls with an inside
  are styled, each in its own livery.
- **The shell and what people put on it.** The Makers' dark ribbed walls and planked floor; painted cladding with the
  doll's livery band up to 2.2 m; tiles, wood, carpet and gratings by room type; rooms of different heights. All of it
  shader patterns (no texture files).
- **Detail.** Ribs, pipes, a cable tray and floor light strips along the corridor; every doorway a set of nested
  arches with a status bar (green open, red shut) and a pictogram sign; shelves with things, plants, crates, lockers.
- **Windows** in the hull-side wall of the galley, quarters, bath and med bay, onto the world outside.
- **Life.** Lamps come up where the Commander is and rest elsewhere; status lights blink; a service drone goes up and
  down the corridor; steam drifts off the engine room's pipes; with boarders aboard the lamps go red and pulse.
- **Art.** A painting for each world landed on (in that world's colour), the crew's mural of the chain in the galley,
  the artifacts found on the quarters' window sill, and the keepsake: nesting dolls on the desk shelf, the smallest
  missing.

## Capabilities

### Modified Capabilities
- `vessel-interiors`: the interior style.

## Impact

- New: `data/scripts/interior/style.lua`, `tests/game/style.lua` (13 reference images), `tests/lua/style_test.lua`.
- Changed: `interior.lua` (styled walls, windows, pictures, blinking lights), `gbuffer.glsl` (surface kinds 5 to 14),
  `main.lua` (the lamps, the drone, the steam, what the rooms show), `dolls/cockpit.lua` (the big bridges), the dolls'
  definitions. Every reference image that shows a doll's inside changes on purpose.
- Presentation only: where the Commander can walk, saves and the simulation do not change.
- **Big spaces.** Hangars: the Makers' arches across the hall, floodlight pylons, lane markings, and by the door a
  gantry, crates, drums and a catwalk. The big bridges: nested arches, floor inlays, the livery along the walls, light
  coves and floor strips, plants; a warm, dim hall instead of a grey one.
- Left for later: mission patches (they need contracts) and Harbour, which is built in the style from the start.

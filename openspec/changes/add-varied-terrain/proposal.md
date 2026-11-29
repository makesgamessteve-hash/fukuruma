# Proposal

## Why

The owner noticed that the worlds look flat and have no water in the screenshots, and asked for realistic planets
with every kind of terrain: grasslands, seas, mountains, desert and ice; dramatic in places, not all the time
(decision 21). Measured: the terrain noise started at continent scale (its finest features about 500 km across), so
within 1 km the ground rose and fell only 2 to 15 m on every world. Landing sites were the first spot found above
20 m, so the sea was rarely in sight. Beaches and wet shores reached 135 and 270 m up, so coastal land was sand.

## What Changes

- **Local relief** on every rocky world, in metres so every world size gets the same scales: hills about 3 km across
  (80 m, twice that in rugged regions), valleys and ridges about 12 km across (250 m, five times that in rugged
  regions), and in rugged regions only (about a third of the land) mountain ranges about 60 km across (up to 3 km);
  per class canyons and dunes (desert) or small craters (airless worlds). The layers fade out at the shore; comets and
  moonlets keep their own shapes. A recipe may change the amounts or opt out (`terrain`). The descriptor's `relief`
  bounds the new heights. Desert mesas get eased risers.
- **Rock on steep ground** from about 15 degrees, near (the terrain material) and far (the chunks' colours).
- **Beaches and wet shores** a few metres high (8 m and 30 m), so coastal land is green where the climate is.
- **Landing sites, a mix** (the owner's choice): by the water (searched up to 200 km from low land, set a kilometre or
  two inland and turned so the sea lies north, away from the chain), on open plains, in the highlands; each on ground
  gentle enough for the pad.
- **Slopes:** a legged doll does not climb a grade steeper than its own (Walker 0.8, Land Explorer 0.5); it stops,
  the ship AI says so, and an autopilot hands back control. Houses, towers and ruins stand on their own ground.
- **Noise graphs** evaluate a node shared by several others once per point (the continents were evaluated two and
  three times): the descent from orbit, with the new terrain, is about 10 % faster than before.

## Capabilities

### New Capabilities
- `varied-terrain`: local relief, shores, slopes, buildings on slopes, shared nodes.

### Modified Capabilities
- `landing-sites`: the mix of sites replaces "the first site is the one the game chose before".

## Impact

- Engine: `gen/noise.c` (memoised shared nodes), `gen/planet.c` (shore bands in metres, rock in the chunks' colours).
- Shaders: `gbuffer.glsl` (rock from about 15 degrees).
- Scripts: `gen/planets.lua` (local relief), `universe.lua` (sites), `chain.lua` (grade), `dolls/walker.lua`,
  `dolls/land_explorer.lua`, `settlements.lua`, `artifacts.lua`, `feedback.lua`, `ship_ai.lua`, `strings/en.lua`.
- Tests: `terrain_relief_test.lua` (new), `chain_test.lua`, `terrain_test.lua`, `waters_test.lua`; recorded state
  hashes (navigation, physics, simulation) and every golden re-recorded on purpose. Positions on the ground change:
  saved games keep their dolls' places relative to the range, on the new ground.

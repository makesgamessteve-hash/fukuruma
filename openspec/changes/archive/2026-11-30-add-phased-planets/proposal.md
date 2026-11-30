# Proposal

## Why

The owner asked for a world's generation in phases: a coarse one good enough from afar in space that sets a plan for
the rest; a more detailed one for the view from orbit (the Space Station), still coarse, only the biggest landmarks;
and the full detail around where the Commander lands, as far as the eye can see, extended lazily wherever they go.
Today every chunk of a world, even seen from space, evaluates the whole terrain graph down to its 3 km hills, five
times for each vertex; the varied terrain made worlds about a third slower to build.

## What Changes

- **Three graphs per rocky world** (`gen/planets.lua`): the plan (the continents; every terrain layer at its mean),
  the region (adds the great landmarks: mountain ranges and canyons) and the ground (every layer, as now). A layer
  left out stands at its measured mean, so the coarser phases lie where the ground does on average and nothing pops.
- **Chunks by phase** (`planet_view.lua`): chunks whose quads are wider than 25 km come from the plan; the rest from
  the region; in a detail zone, chunks with quads of 4 km or less from the ground.
- **Detail zones**: one is planned round the landing site as soon as it is chosen (the plan), and one is added
  wherever the eye comes below 25 km with none covering it; each reaches 80 km and stays for the session. While a
  zone's detailed chunk is being built, the region's chunk stands in.
- **Cheaper chunks** (`engine/src/gen/planet.c`): a vertex's colour and surface layers reuse its height's graph
  value instead of evaluating the graph again (five evaluations become three); `fk_planet_chunk_phase` builds from
  a phase's graph; `planet:chunk(face, level, x, y, phase)`.
- The simulation (heights under the Commander, the physics ground, sites) keeps using the full ground everywhere.

## Impact

- `engine/src/gen/planet.{c,h}`, `engine/src/script/lua_planet.c`, `data/scripts/gen/planets.lua`,
  `data/scripts/planet_view.lua`, `data/scripts/universe.lua`.
- Tests: `tests/lua/phased_planets_test.lua`; planet and descent goldens re-recorded on purpose.

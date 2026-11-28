# Proposal

## Why

The playtests left a list of known issues, and the owner asked to fix them first.

## What Changes

**Easier to see:**
- **Creatures.** A body that fills their size, with these parts:
  - a tapered torso, a neck, a head with a snout, and a tail;
  - jointed legs;
  - stripes and a crest on predators, spots on grazers;
  - glowing eyes, red on predators.
- **Flare.** A burning flare is a stick with a glowing tip, sparking, with a red plume of smoke, as well as its light.
- **Guardian.** An 8 m stone sentinel sleeps on the ruin's plinth. When woken, it rises, turns its red eye to the
  Commander, and spins glowing rings.

**Solid things:**
- **Huts and towers.** They stand in the physics world as fixed boxes. Their body IDs are kept with the chain's state,
  saved with the physics world.
- **Furniture.** It blocks walking inside the dolls, by footprints made from the furniture parts.

**Reading:**
- **Cockpit screens.** Text wraps by words to the screen's width and height. Bridges with many screens get a wider
  console, about 1.5 m per screen.
- **HUD text.** All overlay text has a dark drop shadow, so it reads on bright rooms and skies.

**Hangars:**
- **No world air inside.** Indoor pixels skip the world's atmosphere and fog.
- **Floodlights.** Hangar floodlights may be strong enough to light a doll kilometres away; the engine's light limit
  rises from 1e6 to 1e10.

**The chain:**
- **The station carries Drop Ships, each holding a Continental Explorer.** A Continental Explorer leaves a station only
  inside a Drop Ship.
- **The Drop Ship's place.** At the start, the Continental Explorer's parent is the Drop Ship that brought it down, so
  "up" from the Continental Explorer leads to that Drop Ship.
- **Concept.** The scale table and the press kit show the Drop Ship's place in the chain.

**A bug fixed:**
- **Continental Explorer seat.** A comment had swallowed the Continental Explorer's seat, roughness and metalness.

## Capabilities

### Modified Capabilities
- `ecology`, `artifact-sites`, `native-settlements`, `vessel-interiors`, `cockpits`, `ui`, `doll-chain`, `rendering`.

## Impact

- Lua: `ecology.lua`, `artifacts.lua`, `settlements.lua`, `interior.lua`, `dolls/cockpit.lua`,
  `dolls/space_station.lua`, `dolls/continental_explorer.lua`, `chain.lua`, `main.lua`.
- Engine: `frame.c` (text shadow), `lua_gfx.c` (light limit), `gl_pipeline.c` and `atmosphere.glsl` (indoor pixels).
- Tests: huts, furniture, the carrier rules, text sprites. Every golden with text changes on purpose (the shadow), and
  so do the state hashes (huts in the physics world, the new parent).

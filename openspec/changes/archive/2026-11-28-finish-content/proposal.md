# Proposal

## Why

M13 left these open: more story threads, a visual and juice pass per archetype, music layers, the rest of the UI text
in string tables, and balancing. The owner asked to finish everything open.

## What Changes

- **Two more threads.**
  - "The Wreck": after a rival visit, a distress call puts a wrecked rival ship on the sensors. Its log names a star,
    where the crew left a cache.
  - "The Seed Vault": once two species are found, a harvest starts a seed vault; from then on the biotopes ripen
    faster.
- **A mood per world class** (`archetypes.lua`). Each class gets its own colour grade and motes drifting in the air
  around the Commander on foot:
  - pollen on living worlds;
  - dust on deserts;
  - glittering snow on ice;
  - embers over lava.
- **Music layers.** A new danger track (generated with ElevenLabs) takes over while something hunts the Commander or
  boarders are aboard, and fades back after.
- **String tables.** The cockpit screens' lines, the use hints, the visor's warnings, the suit's lines, the end screen
  and the codex's naming prompt come from the string tables.
- **Balancing.**
  - `docs/BALANCE.md` lists the main rates.
  - `balance_test.lua` checks them against each other.
  - Thieves' raids now come every 7 to 15 minutes (from 3 to 8), since boarders search every room.

## Capabilities

### Modified Capabilities
- `story-threads`, `audio`, `rendering`, `accessibility`.

## Impact

- New: `archetypes.lua`, `story/wreck.lua`, `story/vault.lua`, `data/music/danger.ogg`, `docs/BALANCE.md`,
  `tests/lua/balance_test.lua`.
- Changed: `main.lua`, `story.lua`, `living.lua`, `rivals.lua` (the wreck), `chain.lua`, `survival.lua`,
  `strings/en.lua`, `thieves.lua`. Goldens and hashes change on purpose (the motes and the grades).

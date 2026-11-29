# Proposal

## Why

M16: the game picked one world and one site in every system, so each world was the same small disc. The player now
chooses where the chain goes down (CONCEPT 3; the owner's decision 17).

## What Changes

- **Surveying a world**: on the system map (M, Tab), Enter on a world with ground takes the range to it. Only from
  the controls of a doll in orbit, with nothing of the chain on the ground or in the sky of this system, because each
  world's ground is built round its site. A refusal says why.
- **Sites**: up to three places on the world where there is land, far apart (about 30 degrees and more), offered in a
  menu with what the land is like there (highlands, uplands, the coast, lowlands) and its height. The first is the one
  the game always chose.
- **Each site its own place**: the world key gains the site (`<star>/<world>/<site>` after the first), so its hazards,
  settlements, ruin and digs are its own. The first site keeps the key it had: saves load unchanged.
- **Harbour stays at its world**: from another world it is not within reach.

## Capabilities

### New Capabilities
- `landing-sites`: surveying a world and choosing a site.

## Impact

- Changed: `universe.lua` (sites, `survey`, `key`, `landable`, `can_survey`), `navmap.lua`, `chain.lua` (Harbour's
  world), `main.lua` (the menu, the world key), strings.
- New: `tests/lua/sites_test.lua`, `tests/game/sites.lua`.
- Not yet: contracts that name a world and a site (they name a star).

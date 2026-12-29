## Why

Playtest: the game should start the other way round. The Jump Ship waits in a system of nine planets with a Space
Station at each; on one world the station's Drop Ship has landed and sent out its Continental Explorer, which has sent
out a Land Explorer, and there the player begins.

## What Changes

- A new game's home star has nine planets, one of them with air and seas; its Jump Ship is out, nine of its twenty
  stations each at a planet.
- The Commander starts at the Land Explorer's controls on the home world. Harbour is overhead: the journal leads up the
  chain to its mission board for the first contract.
- The Jump Ship cruises between the system's worlds, giants too, and leaves what it deployed where it is; coming back
  to a world finds its dolls where they stood.
- A landed Drop Ship stays on the ground until it climbs.

## Impact

- `chain.lua`, `universe.lua`, `contracts.lua`, `planet_view.lua`, `strings/en.lua`; `docs/CONCEPT.md`
- Saved games go on as they are. The sandbox for tests keeps its home star.

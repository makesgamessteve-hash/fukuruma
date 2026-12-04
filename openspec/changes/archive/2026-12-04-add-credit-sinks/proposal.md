## Why

The design review (`docs/IMPROVEMENT_PLAN.md`, phase C) found that credits run out of uses after 5 to 8 contracts.
Phases A and B gave reasons to spend (farther tiers pay more; dolls get damaged and robbed); this change gives the
places to spend, all at Harbour.

## What Changes

- **The Harbour yard:** a desk at the concourse's front-right stall (F) with its own menu.
- **Repairs:** a damaged doll (sinkholes, behemoths) is slower and its sensors see less far, by up to half when
  wrecked; it can still be deployed. Its damage is kept through a recall (in the hold, by kind) and a dock. The yard
  repairs it for its size times its damage: Walker 200, Land Explorer 500, Continental Explorer 900, Drop Ship 1 400,
  Space Station 2 200, Jump Ship 3 000 for a wreck.
- **The drive:** the jump's three range steps (×1.5, ×1.4, ×1.3) are no longer researched; the yard sells them for
  600, 2 000 and 5 000 credits. Saves that researched them keep them.
- **Licences:** the board offers contracts only up to the highest tier licensed: tier 1 at the start; licences for
  tiers 2 to 5 cost 500, 1 500, 3 500 and 7 000, one after another. Buying one posts new offers.
- **Economy check:** `docs/BALANCE.md` gets a 20-contract table, and a Lua test runs the same model: the first licence
  within three contracts, tier 4 within twenty, and something left to buy at contract 15.

Out of scope (named in the plan, left out): a Jump Ship sensor ladder, jump charge time and hold size (the game has
neither), fewer bays on a damaged doll, refitting looted modules, and grounding a wreck (the owner chose "slower and
half-blind").

## Capabilities

### New Capabilities

### Modified Capabilities

- `progression`: the Harbour yard; research no longer upgrades the drive.
- `contracts`: licences.
- `doll-chain`: doll damage.

## Impact

New `yard.lua`; `chain.lua` (damage: speed, the hold), `sensors.lua` (range), `contracts.lua` (licence filter),
`research.lua` and `research/tree.lua` (the drive's nodes gone), `interior.lua` and `interior/rooms.lua` (the desk),
strings, feedback, ship AI; tests `yard_test`, `balance_test`, `progression_test`, `secrets_test`; game scenario
`yard`; goldens of the concourse and of the board's offers; `docs/BALANCE.md`.

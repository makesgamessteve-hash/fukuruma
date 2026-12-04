# Proposal

## Why

The design review (2026-12-03; `docs/IMPROVEMENT_PLAN.md`, phase D) found the game wide and shallow. Three of its
systems ask for work and give no decision back:
- **Per-people currencies and their exchange.** They cost a 10 % fee for nothing to weigh.
- **Grime and the bath.** A third chore meter that leads to no choice.
- **Three build systems.** Recipes, outpost modules and doll modules are three menus for one act: goods in, a thing
  out.
- **Two upkeep meters.** Engine wear and life support's air plant are fixed the same way, by walking to a room.

The owner chose to cut them (decision recorded in the plan). This change comes first because the credit sinks
(phase C) and the cost of sealing (phase B) build on the simpler economy and on the one upkeep meter.

## What Changes

- **One currency.**
  - Markets price in credits. Their price still comes from the seed and follows trade, and the people's standing still
    gives its discount.
  - The exchange and the peoples' currencies are removed.
  - A save holding a people's money turns it into credits at the old rate, without the fee.
- **No grime.**
  - Needs are hunger and fatigue.
  - Baths stay as rooms, with their furniture and lights, but offer no use.
  - The wash sound, strings and feedback bundle go.
- **One workshop list.**
  - The workshop's "Make" list holds everything made from goods. Each entry says where it goes: the suit's items, the
    doll the Commander is in, or the outpost at hand.
  - A page shows seven entries ("More" and "Back" on keys 8 and 9).
  - Mods append entries to `economy.WORKSHOP`. `RECIPES`, `MODULES` and `DOLL_MODULES` are gone; no mod in the repository
    uses them.
- **One upkeep meter.**
  - A doll's wear grows while it moves and while the Commander is aboard a doll with life support. The air scrubbers
    halve the second part.
  - Above half, the doll loses speed. When the meter is full, the doll no longer restores the suit.
  - The engine room resets it. Life support stays as a room, with no use of its own.
  - The cockpit screen shows "UPKEEP", and the engineer reports it.
  - A save's air plant wear is merged into the doll's wear (the larger of the two).

## Out of scope

- The credit sinks, the stakes and the difficulty by distance (phases A to C of the plan).
- Removing outposts: the owner kept them.
- Merging hunger and fatigue into one "rest" meter (the review offered it; the owner did not choose it).

## Tests

- `tests/lua/progression_test.lua`: the market in credits with the reputation discount; a save's wallet turned into
  credits; the one workshop list in a doll and at an outpost.
- `tests/lua/living_test.lua`: no grime; the one upkeep meter (moving and aboard), its overhaul, its effects; a save's
  air merged.
- `tests/game/progression.lua`, `tests/game/living.lua`: the market, the workshop list, the bath without a use
  (the new `progress_workshop_list` shot).

# Proposal

## Why

M21: the review found almost no secrets (the sensors listed everything) and a shallow progression (five research
projects, three recipes). The owner chose secrets and deeper progression (decision 17).

## What Changes

- **Secrets** (`secrets.lua`), small enough that only the Exosuit's sensors resolve them, found on foot:
  - two **hidden caches** a world: credits and goods;
  - a **Maker shard**: an exotic sample and a line of the Makers' lore (eight lines);
  - in a story game, one of the **sibling's field notes**: a line of their notes (eight lines), in order.
  F takes one; its text opens in the reader; the lore goes into the codex; the find leaves the sensors.
- **A deeper research tree**: 21 projects in tiers (filter, armour and drive to three tiers; sensors for every doll;
  new: cell chemistry and crystal cells for the suit's power, a rebreather and deep lungs for its oxygen).
- **More recipes**: power cells and air canisters, used when the suit's power or oxygen runs out. The craft menu shows
  two recipes a page (the menu has four keys).

## Capabilities

### New Capabilities
- `secrets`: hidden finds and their lore.

### Modified Capabilities
- `progression`: the deeper tree, the new recipes.

## Impact

- New: `secrets.lua`, `tests/lua/secrets_test.lua`, `tests/game/secrets.lua`.
- Changed: `research/tree.lua`, `research.lua`, `survival.lua`, `economy.lua`, `feedback.lua`, `main.lua`, strings,
  `tests/game/progression.lua` (the paged craft menu).
- New worlds' hazard lists grow: the recorded state hashes change on purpose.

# Proposal

## Why

M17: the review found the 40 marvels were names on the system map. Eight become places on the ground, each with a
danger and a reward (the owner's decision 17), so a world with a marvel is worth going down to.

## What Changes

- **`marvels.lua`**, a registry of ground marvels (mods add more): crystal forest, glass desert, floating islands,
  geyser field, ice cathedrals, fungal network, a ruined city, the Makers' wreck. A world holding one of them (from
  the Wonder Director) has it 0.7 to 1.8 km from the landing site, on dry land, placed from the world's key.
- **On the sensors** as a hazard of its kind and size, so the dolls find it from afar.
- **A danger** while the Commander walks inside it: crystal spires cut a suit that runs; glass and ice drain its power;
  spores load the filter; geysers scald whoever stands at a vent when it erupts; loose stone, falling walls and the
  wreck's sparks wound.
- **A reward** on the first visit, once: crystal, samples, salvage, credits; and the marvel goes into the codex (the
  city and the wreck as artifacts too), with a feedback bundle (chime, burst of light).
- **A look**: built from hull parts on the ground there: spires, glass plates, hanging islands with trees, erupting
  vents, ice spires, glowing caps, tower stumps with a few lit windows, a 520 m Jump Ship hull nose down.

## Capabilities

### New Capabilities
- `ground-marvels`: marvels as places on the ground.

## Impact

- New: `marvels.lua`, `tests/lua/marvels_test.lua`, `tests/game/marvels.lua` (8 images).
- Changed: `main.lua`, `survival.lua` (the codex's marvels), `feedback.lua`, strings.
- Worlds with these marvels get new hazards at the end of their list: other worlds and saves do not change.

# Proposal

## Why

M20: the review found action thin and danger only on foot. The concept's dangers at every scale (CONCEPT 5.2) and the
owner's decision 17 ask for more: weather that hurts, things that threaten the big dolls, swarms, dangerous plants and
more than one kind of ruin puzzle.

## What Changes

- **`dangers.lua`**, each world's new hazards (a sensors world hook, beyond 300 m of the landing site):
  - **micro-swarms** (three, roaming; only the Exosuit resolves them): eat at the suit and its filter within 6 m;
  - **snappers** (four beds of three carnivorous plants, half hidden): bite within reach every two seconds;
  - **a behemoth** (30 to 60 m, roaming kilometres): tramples whoever is on foot in its way, and damages a Walker or
    Land Explorer standing in its path.
- **Weather that hurts** (from the same spells the sky shows): lightning strikes near the suit in a storm (deadly
  within 10 m); a sandstorm loads the filter; snow drains the power.
- **Feedback** for a bolt (thunder, a white flash, rumble), a snap and a trample.
- **Ruins of two kinds**: their pylons show the order by marks (as before) or by height (the smallest first); the
  natives' hint says which. The order itself is unchanged for every world.

## Capabilities

### New Capabilities
- `dangers`: the new hazards and the weather's bite.

## Impact

- New: `dangers.lua`, `tests/lua/dangers_test.lua`, `tests/game/dangers.lua`.
- Changed: `artifacts.lua`, `dialogue/natives.lua`, `feedback.lua`, `main.lua`.
- New worlds' hazard lists grow: the recorded state hashes change on purpose; saved worlds keep their lists.

## Why

The dolls must physically contain each other, but the Continental Explorer's model needed a hold about 24 % wider than the
Drop Ship's model kept clear.

## What Changes

- **Continental Explorer**: the four lift engines sit closer in the rim, the bridge head stands a little further back and the
  mast is shorter; its size (6.7 km) and its seat stay. No building stands in the aft thrusters any more.
- **Drop Ship**: a round hold, clear to 3,395 m from its middle; the flank doors, belly doors, engine and bridge no longer
  reach into it. Its outside stays the same size.
- `tools/models/make_dolls.py` refuses to build either model when it breaks that ball.

Out of scope: the hold's doors stay smaller than the Continental Explorer (the ball would have to open at its belt), and
nothing in the game shows it inside.

## Capabilities

### Modified Capabilities

- `doll-models`: the Continental Explorer fits the Drop Ship's hold.

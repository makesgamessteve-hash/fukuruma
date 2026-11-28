# Proposal

## Why

M8 left hand-authored bridges open, and the owner asked to finish everything open. Until now every bridge was the
same generic cabin, scaled to the doll.

## What Changes

- **Made by hand (`dolls/bridges.lua`).** The bridges of the big dolls get their own furniture behind the seat:
  - the Jump Ship: a star-map hologram table, the jump drive's glowing pedestal and four crew stations;
  - the Space Station: an operations table with the world as a hologram, and comms and traffic stations;
  - the Continental Explorer: a navigation table with the land ahead in relief, and the lift engines' station;
  - the Land Explorer: a chart table under a lamp, and a periscope.
  - The Walker's cab and the Drop Ship's flight deck have no room for more.
- **A bridge lamp.** Bridges more than 8 m deep get a lamp over their middle.

## Capabilities

### Modified Capabilities
- `cockpits`: hand-made bridges.

## Impact

- `dolls/bridges.lua` (new), `dolls/cockpit.lua`, `main.lua`. Tests: cockpit, and the decks scenario's bridge views.

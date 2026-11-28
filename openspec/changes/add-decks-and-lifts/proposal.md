# Proposal

## Why

M8 left lifts, the sector structure for very large interiors, and per-sector changes open. The owner asked for them
after the playtest fixes, so that the big dolls feel vast.

## What Changes

- **Decks.** Big dolls have decks below the main deck: the Land Explorer 2, the Continental Explorer 6, the Drop Ship
  8, the Space Station 11, the Jump Ship 16.
  - Each deck is a corridor of rooms on a theme: habitation, engineering, cargo, research, or agriculture (only where
    biotopes fit).
  - A deck's theme comes from a hash of the doll kind and deck number, so a class of doll is built the same in every
    game.
  - The Jump Ship's decks hold over 150 rooms.
- **Lifts.** A lift lobby with two lift cars sits by the bridge of the main deck and at the start of every lower deck.
  The cars go up and down a deck, and the hint names where they go ("LIFT DOWN TO DECK 2: HABITATION"). The ride has
  a feedback bundle with a new sound.
- **Sectors and changes.** Only the deck the Commander is on is streamed, room by room as before. A door's state is
  kept per deck, and only for shut doors, so a doll with hundreds of rooms stores only what was changed.
- **Layout code.** The corridor-and-rooms builder is shared by the main deck and the lower decks. Lower decks are
  drawn below the main one.

## Capabilities

### Modified Capabilities
- `vessel-interiors`: decks, lifts, per-deck door state.

## Impact

- `interior.lua` (decks, deck plans, the shared builder), `interior/rooms.lua` (the lift lobby), `chain.lua` (the walk's
  layout, the lift, door keys per deck, the deck's frame), `main.lua` (drawing the deck), `feedback.lua`, a lift sound.
- Tests: a decks Lua test and a decks game scenario.

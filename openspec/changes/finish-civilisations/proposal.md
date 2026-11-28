# Proposal

## Why

M11 left these open: tyrant story arcs, rival spacefarers as actors (they were a faction only), and boarding parties
that path through every room. The owner asked to finish everything open.

## What Changes

- **The Tyrant thread** (`story/tyrant.lua`).
  - Near a village the Commander hears rumours of a tyrant. The stronghold (the world's last settlement) goes onto the
    sensors, and the crowned tyrant waits there.
  - A talk with the tyrant decides it:
    - free the people: only when the natives trust the Commander; their reputation rises and they give an exotic
      sample;
    - pay a 30-credit tribute;
    - stand against the tyrant behind the suit's shield; without the shield, the guards' spears.
  - The story framework gains threads with a hand of their own (what F does where they happen) and lines that depend on
    the thread.
- **Rival spacefarers** (`rivals.lua`).
  - On each world their ship comes in, every 15 to 25 minutes, the first visit after 5 to 10 minutes. It is a sensor
    contact, "RIVAL SHIP".
  - It flies to the Commander and hails, then acts on its attitude: a hostile crew takes a doll left alone or boards
    the Commander's doll; a friendly crew puts the ruin on the sensors; the rest pass by. Then it climbs away.
  - It never visits while the Commander is in orbit.
  - Its state lives on the thieves' entity, so 1.0 saves still load.
- **Boarders through every room.** A boarding party walks the main deck room by room: through each open door into the
  room, searching it (a galley loses its stores), then on to the cargo deck. A shut room is passed by; at a shut cargo
  deck they wait as before.
- **Feedback.** Ship AI lines and feedback for the rival's arrival, hail and gift, and for a searched room.

## Capabilities

### Modified Capabilities
- `story-threads`, `factions`, `thieves-and-boarding`.

## Impact

- New: `story/tyrant.lua`, `rivals.lua`. Changed: `story.lua`, `thieves.lua`, `settlements.lua` (the crowned tyrant),
  `ship_ai.lua`, `strings/en.lua`, `feedback.lua`, `main.lua`.
- Tests: civilisations Lua tests and scenario (tyrant, rival, room search). Hashes and goldens change on purpose.

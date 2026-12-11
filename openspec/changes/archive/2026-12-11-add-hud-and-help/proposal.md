## Why

The owner asked for a HUD and an online help: a new player could not see their money, needs, contract or the way on, and
had to learn the keys from the README. They also found the express lift to the Crown still drove into a wall.

## What Changes

- **Visor panels** (`panels.lua`): a status panel (credits, the room or doll the Commander is in, FOOD and REST bars), the
  active contract (name, tier, pay, done), and a minimap: aboard, the deck's rooms round the Commander and the way on
  (the tram waypoint); outside, the dolls and sensor contacts round them. I hides and shows the panels.
- **A key line** at the foot of the visor with the keys that work now (walking, on foot, seated), named as bound. Not on
  touch devices, where the buttons say the same.
- **F1 help** (`help.lua`, a HELP touch button): five pages (the goal, the chain of dolls, on foot, needs and money, the
  keys) with the keys filled in as bound and what the journal asks for next. Left and right or F1 turn the pages; Escape
  or F1 on the last page closes it. The simulation runs on underneath. Opening it plays the UI open sound.
- **The Crown lift's tunnel**: the express lift's 1.5 km level run from the Bow concourse to the shaft is now a lit
  tunnel drawn the whole way (rooms that are drawn, not walked).

Out of scope: a full-screen deck map (the navmap stays), rebinding from the help screen, translated help.

## Capabilities

### New Capabilities

- `hud-and-help`: the visor panels, the key line and the F1 help.

### Modified Capabilities

None.

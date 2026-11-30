# Proposal

## Why

The owner wants every doll's cockpit to feel real: many instruments, levers and buttons to steer with, monitors and
gauges. Today every cabin comes from one generator: walls, window posts, a desk with text screens standing in front
of the windows, two blocks for sticks and a few lit strips. The screens block the view ahead, the controls never move,
and the Walker's cab and the Jump Ship's bridge differ only in size.

## What Changes

- **A real flight-deck layout** in every cabin: a sloped main instrument panel below the windows with its monitors set
  into it (the view ahead stays clear), a glare shield over it, a centre pedestal, side consoles at the armrests, an
  overhead panel, and foot pedals.
- **An instrument kit** (`dolls/instruments.lua`): button grids, toggle switches (some guarded), rotary knobs, round
  gauges with needles, bar gauges, annunciator panels, breaker rows, keyboards, monitors with bezel keys, radar and
  attitude displays, levers, side sticks, twin sticks, a yoke, pedals, engine telegraphs, a guarded jump lever and a
  head-up display glass.
- **A cockpit for each doll, as Lua data** (`cockpit.instruments` in each doll's definition, listed in `dolls/cockpits/<doll>.lua`), suited to what the doll
  does: the Walker's mech cab, the Land Explorer's helm, the Continental Explorer's flight deck, the Drop Ship's
  compact entry cockpit, the Space Station's operations deck and the Jump Ship's command bridge.
- **Living controls (presentation only):** levers, sticks, the yoke and pedals follow the Commander's steering;
  needles and bars show speed, altitude, climb and heading; the attitude display banks with turns; radar sweeps turn;
  lamps show what the doll holds, the autopilot, a slope too steep and the jump drive; annunciators blink.
- The text screens keep what they show (`chain.screens()`) and now sit in the main panel.

## Impact

- `data/scripts/dolls/cockpit.lua` (layout, anchors, moving parts, lamp groups), new `dolls/instruments.lua`,
  `cockpit.instruments` in `walker`, `land_explorer`, `continental_explorer`, `drop_ship`, `space_station`,
  `jump_ship`; `main.lua` passes the doll to `cockpit.draw`.
- Tests: `tests/lua/cockpit_test.lua`; game scenario `tests/game/cockpits.lua` (new); the goldens that show a cabin
  are re-recorded on purpose. No simulation change: the state hashes stay.

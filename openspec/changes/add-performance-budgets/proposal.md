# Proposal

## Why

M14 left the performance pass on target devices open. Frame times can only be measured on the devices themselves, so
this change makes that pass easy to do and guards what can be guarded in CI.

## What Changes

- **Budgets in CI** (`tests/game/budgets.lua`). The heaviest scenes, on the Ultra level's lights and shadows, must stay
  within 400 draws and 600,000 triangles a frame:
  - on foot at the range;
  - a Jump Ship corridor;
  - the station hangar;
  - a biotope;
  - at the Continental Explorer's controls.

  Counts give the same answer on every machine. The heaviest today is about 120 draws and 110,000 triangles.
- **The F3 overlay.** It shows frame time (smoothed), frames a second, draws, triangles and the internal resolution,
  for the device pass.
- **`docs/PERFORMANCE.md`.** The budgets, the targets per device class (60 fps on desktops and desktop browsers at their
  starting levels, 30 on phones at Low), the places to measure, and what to change when a target is missed.

## Capabilities

### Modified Capabilities
- `release`: performance budgets and the device pass.

## Impact

- New: `tests/game/budgets.lua`, `docs/PERFORMANCE.md`. Changed: `main.lua` (the overlay), `CMakeLists.txt`.
- The device pass itself is done by the owner on their devices.

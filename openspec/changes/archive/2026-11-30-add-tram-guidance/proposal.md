# Proposal

## Why

The owner could not find the tram at Harbour and thought it had left without them: the tram stop is 90 m behind
where a new game starts, nothing points to it, and nothing of the tram is drawn (using the stop moves the Commander
along at once). They also saw the floor of the hall to the Jump Ship "flowing": its tiles swim as the camera moves.

## What Changes

- **A tram that waits:** an open car with a canopy waits at every stop, rails run between the stops, and riding, a car
  carries the Commander (presentation; the ride itself is unchanged).
- **A pointer on the visor** at Harbour, to what the journal asks for next: the mission board, then the tram stop, then
  the Jump Ship's ramp, with the distance; at the edge of the visor, with an arrow, when it lies outside the view.
- **Steady floors in giant halls:** indoor surface patterns take their position from the depth buffer instead of
  interpolating it across triangles kilometres long (which was off by decimetres and swam with the sub-pixel jitter).

## Impact

- New `data/scripts/tram.lua`; `main.lua` draws it and the pointer; `data/shaders/gbuffer.glsl` and
  `engine/src/gfx/gl_pipeline.c` (the slice's inverse view-projection and depth range for the G-buffer pass).
- Tests: `tests/lua/tram_test.lua`; `tests/game/story_start.lua` checks the pointer and shows the waiting car. Goldens of
  indoor scenes re-recorded on purpose.

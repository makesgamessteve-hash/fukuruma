# Proposal

## Why

The plan's "After 1.0" item: co-op, with each player in a different doll. The simulation has been command-based and
deterministic since M1, so only the transport and the second player's controls are missing.

## What Changes

- **The link** (`engine/src/platform/net.c`, `fk.net`). One connection carrying lines: TCP on the desktop (BSD
  sockets, Winsock), a WebSocket in the browser. Non-blocking: connect, then poll each frame.
- **The relay** (`tools/relay.py`). Passes each line on to the other players, with TCP and WebSockets on one port.
- **Lockstep** (`data/scripts/net.lua`). Commands are sent 6 ticks ahead; a tick runs once every player's commands for
  it are in (`sim.gate`).
- **Co-pilots.** Player 2 takes the controls of another doll on or over the ground (`pilot`, B / N) and steers it
  (`drive`); the camera sits in that doll's cockpit; a HUD line shows who is who.
- `--coop ADDRESS` on the desktop, `?coop=` in the browser. `docs/COOP.md`.

## Capabilities

### New Capabilities
- `co-op`: two players in one game over a relay.

## Impact

- New: `engine/src/platform/net.[ch]`, `engine/src/script/lua_net.c`, `data/scripts/net.lua`, `tools/relay.py`,
  `docs/COOP.md`, `tests/unit/test_net.c`, `tests/lua/net_test.lua`, `tests/game/coop.lua`.
- Changed: `fk/sim.lua` (the gate), `chain.lua` (co-pilots), `main.lua`, `cli.c`, `app.c`, `script.c`, `web/shell.html`,
  `CMakeLists.txt` (Winsock, the Emscripten WebSocket library).

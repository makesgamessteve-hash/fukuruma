# Co-op

Two players share one game. Player 1 is the Commander and plays as usual. Player 2 is a co-pilot: they take the
controls of another doll on or over the ground (the Continental Explorer, the Exploration Walker, a Drop Ship) and fly
or drive it.

## Running it

1. Start the relay on a machine both players can reach (Python 3, standard library only):

   ```bash
   python3 tools/relay.py --port 7777
   ```

2. Both players start the game with the same seed and the relay's address:
   - desktop: `fukuruma --coop host:7777`;
   - browser: add `?coop=ws://host:7777` to the game's address (`wss://` behind a TLS proxy).

   The first one in is player 1, the Commander. The game waits until both are in. Both games start in the field in the
   universe of the seed they share (`--seed N`, the same on both sides; 1 when none is given), without the title
   screen.
3. Player 2 presses **B** or **N** to take the controls of the next or the last doll, then steers it with the movement
   keys or the left stick.

Saving and loading are off in co-op: a load on one side would part the two games.

## How it works

The games run the same deterministic simulation (`fk.sim`) and only swap their players' commands (lockstep,
`data/scripts/net.lua`). Each game sends its commands for tick `n + 6` while it runs tick `n`, and runs a tick only once
it has every player's commands for it, applied in the order of the players' numbers. A co-pilot's commands are limited
to `pilot` and `drive`; anything else from them is dropped.

The relay (`tools/relay.py`) passes every line from one player on to the others. It takes plain TCP lines (the desktop
game) and WebSockets (the browser) on the same port, so desktop and browser players can play together. Messages:

| From | Line | Meaning |
|------|------|---------|
| relay | `welcome <n>` | your player number |
| relay | `join <n>` / `leave <n>` | another player came in or left |
| game | `hello` | sent once the link is open |
| game | `t <tick> <player> <commands>` | a player's commands for a tick, encoded like a save on one line |

Limits: two players; the relay is not authenticated, so run it only on a network you trust; a player who leaves halts
the other's game until they come back with the same number.

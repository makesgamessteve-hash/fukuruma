# Proposal

## Why

The Jump Ship is 220 km long and carries twenty folded stations. Inside, though, it is the same template as every other
doll: one corridor of rooms, 17 decks stacked by lifts, and one 40 km box hangar that has nothing to do with the twenty
bays in the hull. Its windows show only stars, because the ship's own hull and stowed stations are not drawn while the
Commander is inside. The owner asked for a new interior for the Jump Ship that:
- fits the hull and the room taken by the folded stations;
- has decks to walk between and a hangar to inspect;
- has a faster way than walking to get around;
- has windows in every direction;
- has a bridge on top that is a huge hall with windows all round.

They chose concept A, **the Keel Line**, from three concepts
(https://claude.ai/artifact/2D4TA6Dp8Ai6Roc5V5BbBv).

## What Changes

- **A hull-true interior.** The Jump Ship's rooms are laid out in the hull's own metres, inside the spine and the
  horizontal keel plate. Windows look out at the real ship: its hull, its stowed stations, the world below and the stars.
- **The keel deck.** The main deck runs bow to stern inside the keel plate, with seven stops:
  - the Stern;
  - Frames 1 to 5 (each serves the four stations of the rack behind it);
  - the Bow (the Crown lift, the Drop Ship hangar, the entry ramp).
- **The keel line.** A seated maglev along the keel's axis, with a glazed car:
  - accelerates and brakes at 1 g, up to 1 km/s;
  - about 2 min from frame to frame and about 5 min from bow to stern.
- **Rack galleries and clamp platforms.**
  - At each frame, two glazed galleries run out across the keel plate to the frame ring, with a gallery tram.
  - A collar stop for each station leads to a clamp lift and a glass platform under that station's hull (or over it,
    for the lower racks).
  - Each platform has the station's status screen and a ramp into it.
- **Districts.** Each stop has three lower decks with its own theme: command and crew at the Bow, habitation,
  research, agriculture, cargo, engineering, and the jump drive's chamber at the Stern. Lifts with a ride time join
  them.
- **The Crown.** The bridge is a round glass hall 300 m across on top of the raised bow tower, 18.7 km above the keel.
  An express lift runs up to it from the Bow stop. From the Crown, the whole length of the ship and its racks are in
  view.
- **Hull changes.** The six cradle frames become habitable rings with window bands. The keel plate gets a glazed
  strip over the keel line. The bow tower is raised by 2 km and crowned with the glass dome, and the seat moves into it.
- **Engine.**
  - A back-face culling option for draws, so a hull can be drawn while the Commander is inside it.
  - Interiors can be anchored to the doll's own origin, with a height per deck.
- **Systems that follow:**
  - boarding parties take the new routes;
  - the visor's pointer and the journal lead to the Crown;
  - saved games inside the Jump Ship move the Commander to the Bow stop;
  - the station deploy cue shows at the collars.

## Impact

- `data/scripts/dolls/jump_ship.lua` (hull), new `data/scripts/dolls/jump_ship_interior.lua` (the layout),
  `interior.lua`, `interior/style.lua`, `chain.lua` (frames, rides, lifts), `tram.lua` (lines), `thieves.lua`,
  `contracts.lua`, `main.lua` (the hull drawn from inside, the pointer).
- `engine/src/gfx/gl_pipeline.c` and `engine/src/script/lua_gfx.c` (the `cull` draw option).
- Tests: a new layout test and the `keel_line` game scenario. Goldens of the Jump Ship's interior, cockpit and
  decks are re-recorded on purpose.
- Other dolls keep the generic interior; they can move to hull-true layouts later, one at a time.

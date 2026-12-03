# Proposal

## Why

The owner played the Jump Ship (2026-12-03) and found three problems:
- **The tram stops midway.** A ride goes only to the next stop. On a frame's gallery the next stop after the
  concourse is the station collar, at 11.4 km of the gallery's 22 km, so the tram seems to stop halfway to the frame
  ring. On the keel line, the Bow to the Stern took six rides.
- **The folded stations could not be seen while travelling.**
  - From the survey drone at the Jump Ship's controls, the ship itself was not drawn. The far depth slice was pulled in
    only for dolls the Commander was not sitting in.
  - The twenty stations in the racks were not drawn in the far slice at all: they were one instanced draw, and
    instanced meshes do not show there. The racks looked empty from outside and from the Crown's balcony. Only the
    keel car, close by, showed them.
- **Testing needs a quick way round.** The owner asked for a teleport menu, for testing, to every important point on
  every doll.

## What Changes

- **Choosing a stop:** at a stop of a line with more than two stops (the keel line, a gallery), F asks where to (keys
  1 to 4, "more stops", "stay here"), and the tram goes straight there. Lines of two stops ride on as before.
- **The racks seen:**
  - the dolls riding in open bays are drawn one by one (at most 40 draws: twenty stations, a hull and its lights);
  - a doll the Commander sits in pulls the far slice in like any other, so the drone sees it.
- **The teleport menu (testing):**
  - F2 lists the dolls out in this system, then a doll's decks (numbered, and every deck its lifts reach), then the
    places on a deck: its seat, tram stops, lifts, ramps and rooms;
  - a choice puts the Commander there on foot, at the controls, or out in the Exosuit;
  - long menus take keys 5 to 9 as well, so a page shows seven entries, "more" and "back"; decks carry their number, since some share a name.

## Out of scope

- The engine's instanced draws in the far slices (only flora uses instances otherwise, and it is near).
- The teleport menu on touch and gamepads (four buttons; it is a keyboard tool for testing).
- The design plan from the review (`docs/IMPROVEMENT_PLAN.md`): its own changes.

## Tests

- `tests/lua/interior_test.lua`: a ride straight to the end lounge, past the collar; paging and staying.
- `tests/lua/teleport_test.lua`: the menu, every place on every deck of every doll free to stand on.
- `tests/game/keel_line.lua`: `keel_teleport_menu` and `keel_drone_racks` (the ship from the drone, its racks full);
  `keel_crown_balcony` shows the racks below.
- `tests/game/hangars.lua`: the stop chosen at each ride.

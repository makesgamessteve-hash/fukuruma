# Design: detailed cockpits

## Goals

- Every steered doll gets a cockpit that reads as a real control room at 480 by 270: many distinct instruments,
  controls that move with the steering, gauges that show the doll's state, monitors with content.
- Each doll's cockpit fits its job and size; the six differ at a glance.
- Content stays Lua data: a mod adds or changes a cockpit by listing instruments.
- Presentation only: nothing here changes the simulation (the hashes stay); all within the WebGL 2 baseline and the
  performance budget (400 draws, 600k triangles).

## Non-goals

- Clicking individual buttons or levers. The controls show the Commander's input (keys, gamepad, touch, VR); they do
  not take input themselves. The fixtures the Commander already uses (`use`) stay as they are.
- New simulation state, sounds or player actions. No new action, so no new feedback bundle; moving controls and lamps
  are themselves feedback to steering.

## 1. The cabin (dolls/cockpit.lua)

Metres around the seated eye (x across, +x on the left looking ahead; y up; z forward), as today. The shell keeps its
walls, window posts, ceiling ribs, floor grating, seat and the hand-made bridges behind it (dolls/bridges.lua). The
desk with standing screens is replaced by:

| Surface | Where | Holds |
|---|---|---|
| main panel | sloped 55° from the desk (eye -1.15 m) up to the window sill (eye -0.5 m), across the console | the monitors (text screens), gauges, annunciators |
| glare shield | a lip over the main panel's top edge | warning lamps, a HUD glass on flight decks |
| pedestal | between the seat and the panel, eye -1.5 m, 0.6 m wide | levers, the telegraph, switches, keyboards |
| left / right console | beside the seat at armrest height | sticks, knobs, button grids |
| overhead | over the seat, tilted towards the eye | breakers, switch rows, knobs |
| floor | ahead of the seat | pedals |

Each surface is an **anchor**: an origin, a right vector, an up vector along the surface and its normal. An instrument
is listed as `{kind, on = anchor, at = {u, v}, ...}` with u, v in metres along the surface, so layouts survive a
change of cabin size. Instruments are built in their own frame (x along, y up the surface, z out of it) from hull
parts and turned onto the anchor when the mesh is made.

## 2. The instrument kit (dolls/instruments.lua)

Each builder returns static parts, glowing parts by lamp group, moving parts and text spots:

| Kind | Static | Glow | Moves (binding) |
|---|---|---|---|
| `buttons` | bezel, keycaps (rows by cols) | some caps lit (pattern by seed) | - |
| `switches` | plate, toggles up or down, guards over some | status lamps | - |
| `knobs` | rotary knobs with pointer marks | - | - |
| `gauge` | bezel ring, ticks, label strip | dark face | needle (value) |
| `bars` | frame | segments; lit count follows a value | the lit column (value) |
| `annunciator` | frame | tiles in colours; a steady and a blinking group | - |
| `lamps` | frame | one lamp per item, lit while a state holds (hold counts, autopilot, steep, jump) | - |
| `breakers` | rows of short cylinders | - | - |
| `keyboard` | key grid | - | - |
| `monitor` | bezel with keys round it | the face; a text spot for `chain.screens()` | - |
| `radar` | bezel | face, range rings | the sweep (time) |
| `horizon` | bezel | sky and ground halves | the disc (bank: turn) |
| `lever` | slot plate | - | levers and grips (throttle, lift) |
| `stick` | boot | - | stick and grip (two axes: throttle and turn, or lift and turn) |
| `yoke` | column | - | the wheel (turn), pushed in and out (lift) |
| `pedals` | rails | - | two pedals (turn, opposite ways) |
| `telegraph` | drum, dial | dial lamps | the handle (throttle) |
| `jump_lever` | cage, base | charge bar | the lever (the drive armed: at the bridge's jump fixture) |
| `hud` | frame | the glass, its symbols | - |

Bindings are names read from the doll each frame by `cockpit.readout(doll)` (presentation): `throttle`, `turn`,
`lift` (the drive, or the autopilot's when it steers), `speed` (|speed| over top speed), `climb`, `altitude` (height
over the ground, 0..1 by the doll's working height), `heading` (yaw), `steep`, `auto`, `hold:<kind>` and `time`.
A moving part has a pivot, an axis and a range; its angle is the bound value mapped into the range. Lamps sit in
groups drawn once each: steady, blink A, blink B, and state lamps (lit when bound true or by count).

Draw cost: one static mesh, one glowing mesh, up to five lamp meshes and up to sixteen moving parts per cockpit:
under 25 draws and about 25k triangles for the biggest bridge.

## 3. The cockpits

**Walker (8 m cab): a mech cab.** Twin sticks either side of the seat (both forward with throttle, apart with turn);
foot pedals; a gait lever on the pedestal (speed); three monitors; speed, inclinometer (steep) and heading gauges; a
leg-status annunciator for its six legs; a SLOPE lamp (steep); manipulator-arm joysticks and button grids on the right
console; knobs and switches on the left; an overhead breaker panel.

**Land Explorer (16 m helm): the bridge of a walking city.** Two engine telegraphs on the pedestal (throttle); a
steering lever (turn); five monitors; a radar; speed, gait and heading gauges; an eight-leg status board; ballast bars;
walker bay lamps (hold:walker); keyboards at both consoles; long switch and breaker rows overhead.

**Continental Explorer (22 m flight deck): a heavy aircraft.** A yoke (turn, lift); four throttle levers in a
quadrant; rudder pedals; a HUD glass on the glare shield; an attitude display (bank); altimeter, airspeed and climb
gauges; six monitors; engine bars for its lift engines; a master caution annunciator; land-explorer bay lamps
(hold:land_explorer); a full overhead of breakers and switches.

**Drop Ship (6 m): a compact entry cockpit.** A side stick on the right (lift, turn) and a throttle lever on the left;
a landing-gear lever; two monitors; descent (climb) and altitude gauges; heat-shield temperature bars; a cargo clamp
lamp (hold:continental_explorer); dense switch panels on both consoles and overhead.

**Space Station (18 m): an operations deck.** Station-keeping twin sticks (throttle, turn); a guarded bay-door lever
and the Drop Ship bay lamp (hold:drop_ship); six monitors; a traffic radar; orbit-altitude and attitude displays;
comms keyboards; power bars; an annunciator.

**Jump Ship (28 m): a command bridge.** The command seat's armrest panels: a throttle lever on the left, a stick on
the right; a helm console with eight monitors; the jump drive's guarded lever in its cage with the charge bar; the
station rack board, twenty lamps lit for the stations aboard (hold:space_station), and the Drop Ship hangar lamp; a
star radar; reactor and drive bars; annunciators; long overhead breaker rows.

## 4. Testing

- Lua: every steered doll's cockpit builds with its instruments; each has at least a set number of controls and
  lamps; every listed kind and anchor is known (a mod's mistake names the instrument); moving parts follow the
  bindings (a throttle lever leans with the throttle, the rack board lights as many lamps as stations aboard); the
  draw stays within its draw count; screens keep their text.
- Game: `tests/game/cockpits.lua` sits in each seat in turn, steers, and screenshots the cabin ahead and the console
  below; the state hash is unchanged by drawing the cockpits.
- Goldens of every scene that shows a cabin are re-recorded on purpose; budgets stay green.

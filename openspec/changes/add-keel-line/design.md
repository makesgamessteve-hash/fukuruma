# Design: the Keel Line

All figures are in the Jump Ship's frame: x to starboard, y up, z to the bow. They are in metres unless given as hull
units L (L = 220 km). This document is authoritative for the numbers; the layout code derives them from
`dolls/jump_ship.lua` so the two cannot drift.

## 1. The hull as it is, and what changes

| Part | Today | After |
|---|---|---|
| Spine | lathe, radius 4.4 km, z −92.4…+92.4 km | unchanged; it holds the keel line and the districts |
| Horizontal keel plate | 176 m thick, ±22 km wide, z −70…+97 km | unchanged |
| Spine windows | none | four lit strips along the spine between the plates, z −74…+85 km |
| Vertical keel plate | 660 m thick, ±22 km high | unchanged |
| Cradle frames | 6 tori, r = 27.5 km, tube 1.1 km, at z = −69.3, −36.3, −3.3, 29.7, 62.7, 95.7 km | two rows of window bands on each face |
| Bays | 4 racks of 5; stations folded 21 × 21 × 31 km at (±11.44, ±11.11) km | unchanged |
| Bow tower | top at y 18.7 km, seat at (0, 16.5, 110) km | raised 2 km to y 20.7 km, crowned by the Crown (plinth and glass dome at z 102.9 km); the seat moves into the Crown, and the sensor spire behind it |
| Drop Ship bay | under the tower, z ≈ 103 km | unchanged; it becomes the Drop Ship hangar |

The frames sit in the 0.8 km gaps between the bays. Each station's stern end faces a frame across about 400 m. An
upper station's belly hangs about 530 m above the keel plate; a lower station's back hangs as far below it.

## 2. Hull-true interiors

- `interior.layout(kind)` may return `hull_true = true`.
- Its rooms are then in the doll's frame, as above, and each deck has its own floor height: `layout.levels[deck] = y`.
- `chain.interior_frame` then uses the doll's origin and yaw. It no longer anchors at the seat with a fixed 5 m step
  per deck. Generic interiors stay as they are.

## 3. The ship drawn from inside

- `chain.draw` today skips the doll the Commander walks in. For a hull-true doll it draws the hull with a new
  `cull = true` draw option, in the planetary slice and again in the local one (the planetary slice starts 400 m out).
  Its stowed dolls are outside the rooms and are drawn as before.
- From inside a closed part (the spine, the plates), that part's faces point away and are culled, so the room's
  windows show what lies beyond: the frames, the stations, the tower, the world and the stars.
- The rooms' own walls, floors and window frames are what the Commander sees as "the ship".
- `hull.build` parts must wind outward. A test checks every part of every doll's hull: closed, with a positive volume.
  Lathes now wind outward on every axis, caps included, whichever way their stations run.
- Engine: `cull` is set per draw in the G-buffer pass (`glEnable(GL_CULL_FACE)`, back faces). The shadow passes keep
  both faces, so the hull still shades the rooms inside it from the sun. It is WebGL 2 baseline and costs nothing when
  unused.
- Glass: windows remain openings with frames and mullions, as today; there is no transparent pass. Floor and ceiling
  windows are openings with a lit mullion grid. They are walkable, and the free space ignores them.

## 4. Floor plan

### 4.1 The keel deck (deck 1, floor y = +70 m, inside the keel plate)

- **The keel line:** a glazed tube along x = 0, from the Stern stop (z −88 km) to the Bow stop (z +95.7 km).
- **The seven stops:**

| Stop | z (km) | Serves | District theme (decks 2–4) |
|---|---|---|---|
| Stern | −88.0 | the jump drive chamber, engines | engineering, jump drive chamber |
| Frame 1 | −69.3 | rack 5 (z −52.8 km) | cargo |
| Frame 2 | −36.3 | rack 4 | research |
| Frame 3 | −3.3 | rack 3 | habitation |
| Frame 4 | 29.7 | rack 2 | agriculture |
| Frame 5 | 62.7 | rack 1 | habitation |
| Bow | 95.7 | the Crown, the Drop Ship hangar, the entry ramp | command and crew: clone bay, suit bay, galley, quarters, med bay |

- **Concourse:** each stop has one, 120 m across and 200 m along, 12 m high, around the platform. It has skylights to
  the stations above and floor windows to the stations below. Its lift lobby has lifts down to decks 2–4 of the
  district.
- **Rack galleries:** at each of Frames 1–5, two galleries run from the concourse to ±22 km. Each is 30 m wide,
  glazed in the roof, the floor and the wall facing the rack.
  - A gallery tram (a line of its own) stops at each collar (x = ±11.44 km) and at the end lounge (x = ±22 km).
  - The end lounge looks out along the frame ring and down the length of the ship.
- **The Drop Ship hangar:** under the tower at the bow, the bay's box (15.4 × 11 × 13.2 km), with the Drop Ship docked
  at full scale and its ramp. It is entered from the Bow concourse.
- **The entry:** the ramp from Harbour's berth arrives at the Bow concourse; this is the spawn.

### 4.2 Collars and clamp platforms

- Each of the twenty stations has a collar stop in its frame's gallery.
- Upper station: a clamp lift goes up 530 m to a glass platform (40 × 40 m) under its belly. Lower station: down to one
  over its back.
- On the platform:
  - The station's status screen shows its number, READY or DEPLOYED AT its world, and its fold state.
  - A ramp leads into the folded station's interior (the docked-doll path as today, with the bay's index).
  - A bay whose station is out shows the empty cradle and its clamps open.

### 4.3 District decks (decks 2–4 of each stop)

- These reuse the generic corridor-of-rooms builder with the district's theme.
- Floors are at y = +55, +40 and +25 m. The keel plate is 176 m thick, so they stay inside it.
- Every room keeps its hull-side window. Here that means a floor window or a wall window into the rack, whichever is
  nearer.

### 4.4 The Crown

- A round hall 300 m across, at y 20.7 km over z 103 km, under a glass dome 60 m high.
- Its free space is a disc made of rects; its wall is a 48-segment glass ring with mullions.
- The command dais is in the middle, with the seat and the cockpit's instruments as today. The star map table is at
  the front, and the existing four crew stations are on the dais.
- The express lift from the Bow stop climbs 20.6 km.

### 4.5 As built (phase 3)

- **Deck numbers:** 1 the keel deck (the main deck: boarders, room upkeep and the like keep working on it), 2 the
  Crown, 3 the Drop Ship hangar, 4–24 the districts (three under each stop, stern to bow), 25–44 the twenty platforms
  (bay order). `dolls/jump_ship_interior.lua` builds each on demand; `interior.find` looks for a fixture on any deck.
- **Lifts** name the deck they go to (`to`). The car out on the other deck is the one whose `to` is the deck left.
- **A docked doll keeps a deck:** a station or the Drop Ship docked in the Jump Ship keeps the platform's (or the
  hangar's) deck. The Jump Ship docked at Harbour walks its own decks, placed where Harbour draws it.
- **Platforms** sit 14 m under (or over) the point where the folded station comes nearest the keel on its middle
  line, found in its mesh. Its folded rings leave gaps, and under a gap there is nothing to see.
- **The keel line's stops run from the Bow aft**, since that is where the Commander comes aboard. The rides use the
  existing tram (12 s at most) until phase 4.
- **District decks** carry an `origin` (where their corridor starts in the hull). Frame 1's top deck is the hold:
  rooms, then one cargo deck, where boarders head.
- **Big halls** bring their own lamps (`room.lamps`) and load distance (`room.reach`). Glass walls are windows between
  a sill and a lintel with mullions every 4 m; glass floors and ceilings are a grid of mullions every 6 m.
- **The Crown's cockpit is open** (`cockpit.open`): the consoles, the seat and the bridge's furniture stand on the
  Crown's floor without the cabin's walls, ceiling and posts.

## 5. Getting around

| Way | From → to | Speed | Time |
|---|---|---|---|
| Walking | anywhere on a deck | 1.4 m/s (sprint 6.3 m/s) | as far as the deck |
| Keel line | stop → stop | 1 g up to 1 km/s, 1 g braking | about 2 min frame to frame, about 5 min stern to bow |
| Gallery tram | concourse → collar → end lounge | 200 m/s, 0.5 g | about 1 min to a collar |
| Clamp lift | gallery → platform (530 m) | 20 m/s | about 30 s |
| District lift | between decks 2–4 and the keel deck (15 m a deck) | 3 m/s | about 5 s a deck |
| Crown lift | Bow → Crown (20.6 km) | 1 g up to 400 m/s | about 1 min 30 s |

- **Rides** generalise today's tram ride (`walk.ride`). A ride carries a line, a target, a speed and a profile
  (acceleration, top speed). It is integrated in the simulation each tick, with no randomness.
- **Lifts** become rides along y. The frame's height eases from one deck's level to the other's, and the walk is held.
- **Commands** stay the same: use at a stop, at a lift. The co-op and save paths are unchanged.
- **The cars** are presentation:
  - a keel car 24 m long with a glass roof and seats, which the Commander sits in;
  - gallery cars like today's tram;
  - glass lift cabins.

### 5.1 As built (phase 4)

- Rides on a line whose stops carry a profile (`accel`, `top`) move by `chain.pace`: up by the acceleration, at most
  the top speed, never faster than they can stop in the metres left, at least 1 m/s. Lines without one (Harbour's
  tram) keep the old pace. The keel line runs at 9.81 m/s² up to 1 km/s (`jsi.KEEL_LINE`), the galleries at 4.9 m/s²
  up to 200 m/s (`jsi.GALLERY_LINE`).
- A lift with a deck to go to (`to`) is a ride along its shaft (`walk.lift`): the shaft's length in the doll's own
  frame, at `chain.lift_profile` (a deck's step at 3 m/s; shafts over 500 m at 1 g up to 400 m/s). The deck changes
  when it stops; the eye moves between the two decks' frames as it goes (`chain.walk_eye`), in a glass cabin.
- The hand rests while a lift travels ("IN THE LIFT"). Arrivals have their own feedback (`tram_stop`, `lift_stop`), and
  reading a station's status gives the console's (`inspect`). Riding, the camera leans with the acceleration (scaled
  by the comfort setting's head bob, never in VR).
- The keel car is 24 m long with rows of seats under a glass roof on ribs; the galleries keep the open car.

## 6. Systems that follow

- **Boarding parties** come aboard at the Bow concourse. They ride to the nearest district with a cargo deck and walk
  its rooms (`thieves.path` gets the hull-true layout's route). The shut-door logic is unchanged.
- **The visor's pointer**, inside the Jump Ship with a contract to fly: the Crown lift, then the seat. In the
  Crown: the seat. With "inspect" in the journal (a new tutorial hint): the nearest collar.
- **The journal's lines** "BACK TO THE JUMP SHIP" and "TO THE BRIDGE" name the Crown.
- **Deploying a station** (T from the seat) is unchanged. The stowed station eases out of its bay, and its collar
  shows DEPLOYED.
- **Saved games:** a walk in the old Jump Ship layout (no `walk.v`) is put at the Bow concourse spawn on load.

### 6.1 As built (phase 5)

- **Boarders** come aboard into Frame 1's hold (its top district deck, `boarding_deck`) rather than riding there from
  the Bow; their doors are that deck's, and sealing shuts every deck's doors.
- **The visor's pointer aboard** (`jsi.waypoint`): in the Crown, the seat; on any other deck, its lift up; on the keel
  deck away from the Bow, the keel line's nearest stop (out in a gallery, its own tram's); at the Bow, the Crown's lift.
  Docked at Harbour with no contract or a finished one, it leads the other way: down from the Crown and to the ramp.
- **The journal**, aboard with a contract to fly (docked or not), names the Crown and its lift at the Bow.
- **The stations' cues** (`jsi.cues`): a lamp on a post at every collar's clamp lift and the platform's screen, green
  while the station is aboard, amber once it is out. There is no collar journal step: nothing asks the Commander to go
  to one, so the pointer never does.
- **Saved games:** after loading, a walk on a deck that is gone goes to the keel deck, and a walk off the floor (the old
  layout's places) goes to its deck's spawn (`chain.settle_walk`).

## 7. Feedback bundles

| Action | Sound | Particles and light | Camera | Rumble |
|---|---|---|---|---|
| Keel line departs or arrives | the tram chime, the engine loop pitched up | platform lamps sweep, the car's strip goes from green to blue | push back with the acceleration (comfort-scaled) | short and low |
| Gallery tram | the tram chime | the strip lamps | a small push | – |
| Lift | the lift hum | the cabin's light band runs along | a slight dip at the start and stop | short |
| Inspecting at a collar | the console beep | the screen lights up and the clamps' lamps blink | – | – |

No new audio is generated (the owner's instruction); existing sounds are reused.

## 8. Rendering and performance

- The rooms stream as today. The galleries are single long rooms; the concourses and the Crown are kept loaded
  while near.
- A layout this long already uses the planetary slice: the berth hall needed it too.
- The hull and its twenty stowed stations are already drawn from outside. Seen from inside, the cost is the same.
- `tests/game/budgets.lua` gains a frame budget for the Crown and for a gallery.

## 9. Risks

- **Hull winding:** a part that winds inward would vanish when seen from outside once `cull` is set. The winding test
  catches this, and culling is used only for the walked doll.
- **Seeing through the keel plate:** from inside the plate, the plate itself is culled. Rooms have walls, so only their
  windows show out.
- **Ride length:** 2 minutes between frames is real time. If it feels long in play, the top speed is one constant
  (`KEEL.top`).
- **Scope:** other dolls keep their generic interiors; hull-true layouts are opt-in per doll.

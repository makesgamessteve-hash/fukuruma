# Design: the Jump Ship at its full scale, readable

## 1. Precision (phase 1)

- **The problem:** `interior.room_mesh` and the streaming cache build each room's walls, floor and furniture with
  vertices in the doll's interior frame. On the Jump Ship that frame is the hull's, so a room at the Bow has
  vertices near z = 100,000 m. A 32-bit float there has steps of 7.8 mm, and the shader's model-view product cancels
  two large numbers. Seams and coplanar trims shimmer as the eye moves.
- **The fix:**
  - each room mesh (and each kilometre-long rail or tram tube) is built relative to its own centre `(cx, cz)`;
  - the cache keeps that centre beside the mesh;
  - the draw matrix gains the translation, computed in Lua's doubles before `fk.gfx.camera` takes out the floating
    origin.
  - the draw passes the centre as `origin`, so the procedural surface patterns (keyed to the mesh's own space) keep
    their phase across rooms.
- Vertices then stay within a room's half-size: millimetre-exact for rooms up to a few kilometres.

## 2. Depth (phase 2)

- **Today:** four slices share a 24-bit depth buffer: near (0 to 0.03), local (0.03 to 0.75, the camera's own
  0.05 to 400 m), planetary (0.75 to 0.9, 400 m to 20,000 km) and celestial. Resolution is about d^2 / (near *
  share * 2^24): 7 cm at 200 m in the local slice, 0.1 m at 10 km and 10 m at 100 km in the planetary one.
- **Sub-slices:**
  - The engine divides the local slice into two and the planetary slice into four sub-slices, geometrically between
    their near and far planes (local: 0.05 m, 20 m, 400 m; planetary: 400 m, then three equal steps of the ratio up
    to its far plane).
  - Each sub-slice has its own projection and its own part of the depth buffer, nearer ones in front.
  - Scripts still say `slice = "local"` or `"planetary"`.
- **Routing:**
  - a draw goes into every sub-slice of its slice that its bounding sphere (the mesh's centre and radius through the
    draw matrix) reaches in view depth;
  - draws without bounds (instances, particles) go into all of them;
  - shadows still come from the near and local slices.
- **Shaders:** turning depth back into a position takes the slice ranges as arrays (up to eight), not a `vec4`.
- **Expected:** local 20 to 400 m resolves about 0.3 mm at 200 m; planetary 2.5 to 15 km about 2 cm at 10 km;
  15 km to 550 km about 0.3 m at 100 km.
- **Cost:** a big hull seen from within is drawn into several sub-slices. The budgets scenario measures it.
- **Coplanar surfaces:** a pass over the Jump Ship's rooms and hull found where two surfaces lie in one plane, and
  moved one of each pair a little:
  - the two keel plates crossing end in the same planes, so the flat one is longer by 0.001 of the hull;
  - the bow doors' light strip was set in the doors' face, so it is moved in by half its depth;
  - the Crown's floor lay exactly on the tower's roof and on the dome's base, so the floor is 0.3 m higher and the
    base 0.2 m lower;
  - glass floors' frames sit 2 cm below floor level, so where a balcony meets a hall the hall's floor wins.

## 3. The Crown on the bridge tower; lifts and ramps (phase 3)

- **The bow tower** rises above the dorsal plates (y 0.125 L): its top and the Crown at about 0.14 L, so from the
  observation balcony the spine, the racks and the jump ring lie below. The seat, `jsi.CROWN_AT`, the express lift's
  height and the hull's dome follow.
- **Lifts:** every lift on the Jump Ship's decks gets a visible car with doors and a frame (as the other dolls'
  lift rooms have). The express lift from the Bow to the Crown rides in a glass shaft drawn round the rider, with a
  ring every 100 m and the height shown, clear of the concourse's walls (its stop is moved off the wall).
- **The express lift's way** (built): its stop at the Bow is by the concourse's front wall, which opens there; the
  ride runs level to the shaft's foot under the Crown's lift (the fixture's `via`), then straight up. Its length is
  that whole way, so the lift's profile and the eye follow it.
- **Ramps:** the Drop Ship's ramp in its hangar, and the ramp up into the ship at Harbour, are drawn.

## 4. Structure (phase 4)

- **The keel line's tube:** a rib and a lamp every 50 m, near enough to stream past the car; rails and floor stripes
  every 5 m. The frames' rings, each in its own colour, and the stations passing over the glass.
- **Signs:** at each stop and each frame, big lit signs with the stop's name and the distance to the Bow and the
  Stern.
- **Galleries and concourses:** columns every 25 m, lamps over the walkways, a colour for each frame, landmarks
  (fountains, the stop's name in the floor).
- **Riding:** a speed and distance readout on the visor while riding the keel line or the express lift.

- **Built:** `jsi.structure(room)` adds the parts (the layout's `structure` hook in `interior.room_mesh`); each stop
  has a colour (`jsi.COLOURS`, the nearest stop's along the keel); the signs' words are drawn on the visor over their
  boards within 150 m (text in the world is screen text, as the scan labels are: it is not hidden behind walls); the
  readout is `chain.ride_readout`. The columns and fountains are walked round (`layout.solid`).

## 5. Human-scale cockpits (phase 5)

- The Commander walks the dolls as a person (1.77 m, eye at 1.65 m). The cockpits are sized for the 3.6 m Exosuit
  (the seat's eye 2.7 m above the floor, instruments at 1.25 to 1.4 times).
- **The change:**
  - every cockpit is sized for a person: the seated eye about 1.2 m above the floor, instruments at 1.0;
  - panels, consoles, the seat and the overhead brought down and in;
  - the cabins keep their room;
  - `cockpit.EYE` and `interior.EYE` agree on the seat.
- The screens' text keeps its size on the visor (it is projected).
- **Built:** `cockpit.EYE` is 1.2 m; the dolls' seat points stay where they were, now `cockpit.FLOOR` (2.7 m) over
  the cabin's floor, and `chain.seat` puts the seated eye 1.5 m under them, so every floor stays put. The seat,
  consoles, panels and instruments are the suit's layout scaled by `cockpit.G` = 1.2 / 2.7 round the eye: the layout
  checks hold as they were, the keys 3 to 4 cm apart. The main console still reaches the windows (on an open bridge it
  ends behind its panel); the sill comes down under the seated eye. From the seat the view is nearly the same; standing
  beside it, the seat and consoles are a person's.

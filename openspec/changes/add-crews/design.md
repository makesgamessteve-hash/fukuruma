# Design: crews aboard the dolls

## 1. Who is aboard

Owner's numbers (2026-12-01): the whole crew is people, each with a name, a job, a cabin, a mess and a day.

| Doll | Bridge officers | Crew in all (officers included) | Families aboard |
|---|---|---|---|
| Walker | 1 | 6 | none |
| Land Explorer | 3 | 48 | none |
| Drop Ship | 4 | 80 | none |
| Continental Explorer | 6 | 320 | none |
| Space Station | 8 | 1,500 each | about 500: partners and 300 children |
| Jump Ship | 12, in the Crown | 12,000 | about 4,000: partners and 2,500 children |

- **The first doll of each kind** has its officers written by hand (34 people, §2). This is the doll the game starts
  with.
- **A station deployed later** (one for each new world) gets eight generated officers. Their names come from name
  tables, their faces from the generator, and their personality from one of twelve archetypes (§3), each with a
  three-step thread.
- **Every member of a crew is a person:** a name, a face, a job and a department, a cabin, a mess, a workplace, a
  watch, and one or two pastimes (a bar, a court, the pool, the gym, a club). Children have a family cabin, a school
  and a playground instead of a job and a watch.
- **Permanent but lazy:** a person is a pure function of the world seed, their doll's id and their index: generating
  them again gives the same person, so nobody is stored until something about them changes.
  - `crews.person(doll, i)` returns them; `crews.where(doll, i, t)` gives the place their day puts them at ship time
    `t` (their schedule is part of their seed).
  - Nobody is simulated while out of reach. When the Commander enters a room (a cabin, a workplace, a mess, a bar, a
    court) or a keel car or lift, the people whose day puts them there at that hour are evaluated and drawn. Riders in
    a car are drawn from those whose day has them commuting along that line at that hour.
  - Per-person state is sparse: only what play changed (a talk, a thread step, a moved cabin) is saved, keyed by the
    person's id.
- **Rosters are simulation state** (on the chain's entity: `crews.state() = {rosters, of}`):
  - `rosters["drop_ship#1"] = {kind, n, officers = {{role, written | seed, sex, name, archetype, thread}}, changed,
    doll}`;
  - `of[doll_id]` is the roster a doll has.
  - **Numbered per kind:** a doll's id is new each time it leaves a hold, so a deployed doll takes the lowest free
    roster of its kind and keeps it while it is out. A Drop Ship recalled and sent out again has its crew back; roster
    1 of each kind holds the written officers.
  - A roster is made when its doll first exists, from a named stream of the world seed and the doll's id, and saved
    with the game.
  - Games saved before crews existed get theirs made on load.
  - Ids are stable across saves and co-op.
- **The written officers keep their places in the rosters;** everyone else is generated, the first dolls
  included.
- **Crews stay with their doll.** They do not follow the Commander out in the Exosuit, and they are not lost: there
  is no injury, no death and no morale.

## 2. The written officers

| Doll | Role | Name | In a line | Bonus (always, while the doll has its crew) |
|---|---|---|---|---|
| Walker | Co-pilot | Tamsin Okoro | a former mountain guide; dry, calm, counts steps | the Walker takes slopes 10 % steeper |
| Land Explorer | Driver | Ilya Brandt | talks to the engine; hates roads | the Land Explorer 10 % faster |
| Land Explorer | Navigator | Sun-mi Hale | maps everything twice | its sensor contacts last 50 % longer |
| Land Explorer | Engineer | Dario Quell | fixes what is not broken yet | its wear 25 % slower |
| Drop Ship | Pilot | Noor Vasquez-Lind | the best landing you never felt | its autopilot 10 % faster |
| Drop Ship | Co-pilot | Felix Ambe | reads the weather like a book | hazards ahead seen 50 % farther off |
| Drop Ship | Loadmaster | Greta Solberg | everything strapped down twice | its galley stores last 25 % longer |
| Drop Ship | Flight engineer | Kofi Mensah-Hart | sings to the reactor | its wear 25 % slower |
| Continental Explorer | Pilot | Aurelio Danz | flies low for the view | 10 % faster below 5 km |
| Continental Explorer | Navigator | Hira Qadir | collects coastlines | its sensor contacts last 50 % longer |
| Continental Explorer | Sensors | Mateus Ferro | hears things in the static | its sensor range 15 % longer |
| Continental Explorer | Comms | Lena Arkwright | speaks to everyone, natives included | reputation gains 20 % larger |
| Continental Explorer | Engineer | Yusuf Kell | spreadsheets for everything | its wear 25 % slower |
| Continental Explorer | Medic | Ana Ribeiro | patches people and plants | the suit mends 50 % faster aboard |
| Space Station | Station chief | Irena Volk | strict, fair, misses her garden | contract pay 5 % higher |
| Space Station | Operations | Tobias Wren | runs on tea and lists | the station's stores last 25 % longer |
| Space Station | Survey | Mei Lin Achterberg | wants to name a mountain | research 20 % faster |
| Space Station | Traffic control | Saul Ondine | talks every ship home | a Drop Ship catches its station 10 % faster |
| Space Station | Comms | Priya Varghese | collects rumours | rival spacefarers start 10 points friendlier |
| Space Station | Engineering | Bram Coetzee | builds models of the dolls | the station's wear 25 % slower |
| Space Station | Medical | Dr Hamid Rostami | worried about everyone | a clone wakes fed and rested |
| Space Station | Life support | Ines Calloway | grows the air | the suit's air lasts 10 % longer |
| Jump Ship | First officer | Marguerite Ashby-Kato | knew the sibling; does not say so at first | contract pay 5 % higher |
| Jump Ship | Helm | Rafael Inoue | never lets go of the stick | a Drop Ship catches the Jump Ship 10 % faster |
| Jump Ship | Astrogator | Oyelaran Dube | names stars after people he misses | the jump range 10 % longer |
| Jump Ship | Jump-drive engineer | Kasimir Lund | afraid of the drive, loves it anyway | the jump range 5 % longer |
| Jump Ship | Sensors | Elif Demir | sees patterns in the Makers' marks | its sensor range 15 % longer |
| Jump Ship | Comms | Joaquín Reyes | Harbour's gossip, in both directions | faction reputation gains 10 % larger |
| Jump Ship | Operations | Hanne Bakke | made the keel line run on time | the keel line and the lifts 20 % faster |
| Jump Ship | Chief engineer | Ngozi Adeyemi | knows every frame by its creak | the Jump Ship's wear 25 % slower |
| Jump Ship | Rack master | Viktor Halloran | keeps the twenty stations like a stable | a deployed station starts with half again as many meals |
| Jump Ship | Flight control | Aiyana Torres | was a Drop Ship pilot; misses it | the Drop Ship's autopilot 10 % faster |
| Jump Ship | Medical officer | Dr Paulo Santangelo | collects patients' stories | the suit mends 50 % faster aboard |
| Jump Ship | Quartermaster | Freya Lindqvist | haggles for fun | galley stores 25 % longer; prices 5 % lower |

- **Composition:** bonuses compose with research and the doll modules by multiplying the same factors. Each line
  that computes a factor asks `bonus.lua`: `bonus.factor(key, doll)` (or `bonus.sum` for the rivals' points,
  `bonus.has` for the clone). It has no dependencies, and `crews.lua` tells it who gives what. The keys are wear,
  stores, station_stores (living.lua); speed, low_speed, autopilot, drop_autopilot, catch (the target's crew), grade, rides
  (chain.lua); sensor_range, contacts, hazard_reach (sensors.lua); pay (contracts.lua); reputation and rivals
  (factions.lua); jump_range (universe.lua); research (research.lua); prices (economy.lua); and air, mend and
  clone_rested (survival.lua).
- **Changed from the first plan (2026-12-02):** six bonuses had nothing to act on and were given ones that do:
  - jumps do not wear the hull, so Lund lengthens the jump range;
  - the teleport has no cooldown, so Wren makes the station's stores last;
  - the sites menu has no room for a fourth site, so Achterberg speeds up research;
  - Qadir's contacts last longer, like the Land Explorer's navigator;
  - a clone already wakes with a full suit, so Rostami's wakes fed and rested;
  - the med bay heals at once, so the medics make the suit mend faster aboard their doll;
  - the Jump Ship orbits and does not turn, so Inoue holds it steady for a Drop Ship catching it.
- **Values:** these are a first balance, tuned in play like the rest (`docs/BALANCE.md`).

## 3. Archetypes (generated officers)

- **The twelve archetypes:** the veteran, the joker, the rookie, the scholar, the worrier, the stoic, the romantic,
  the collector, the tinkerer, the homesick, the believer (in the Makers) and the rival.
- **Each archetype has:** a greeting, three report phrasings, small talk, and a three-step thread template filled in
  with the officer's name, world and doll.
- **A generated officer's bonus** is their role's (§2), at half the written officer's value.

## 4. People

- **Figures** are built from the MakeHuman base mesh and its morph targets (CC0, in `data/people/human.bin` with a
  `CREDITS.md`, written by `tools/people/build_human.py`), as in the style renders the owner chose from.
  - **The file:** the body, the tights and the eyes (16,326 vertices); 362 targets as signed bytes times a scale per
    target (the macros for child, young and old, and the face targets); parts with three levels of detail each.
    Coarser levels are decimations snapped back onto base vertices, so the targets still apply. 4.5 MB.
  - **The engine (`assets/human.c`, `fk.human`):** a person's macro values (sex, age, build, ancestry mix) and 26 face
    targets come from their seed. The morph, the meshes and the portrait take about 10 ms a person, so they run
    where asked rather than on a job. They are cached for as long as the person's look is kept.
  - **Skeleton:** skinned on the base mesh's default rig, reduced to 17 bones: pelvis, spine, chest, neck, head, two
    arms of three, two legs of three, with the rig's weights (four per vertex). Each joint is the mean of base
    vertices, so it follows the morphs.
  - **Levels of detail:** the full mesh within 4 m (talks, the bridge), 30 % of it to 12 m and 10 % beyond. Each
    figure is two draws (the body: skin, eyes, brows, hair and beard; the clothes) plus one for small hull parts.
- **Parts:**
  - **skin:** the head, neck, forearms and hands;
  - **suit:** the tights below a straight neckline, with shoes, a belt and cuffs painted in;
  - **sleeves:** forearms, drawn unless rolled up;
  - **eyes**;
  - **brows** and **beard**;
  - **hair:** crop, short, bun, bob, or bald. Hair, brows and beards are shells over the skin that thin to nothing at
    their edges. The bun's knot, glasses, a headset and the uniform's collar are small hull parts on the head and
    chest bones.
- **Variation from the seed:**
  - **height:** every adult is the Commander's height (1.77 m), as the owner asked; children are scaled by their age.
    Build varies;
  - skin tone (three ranges mixed by ancestry), face shape (the face targets), eye colour, brows, age (the macros,
    grey hair);
  - hair: the four styles and bald, in natural colours greying with age; beards on a third of the men;
  - accessories: glasses (a quarter of those over 40) and a headset (comms and flight).
  - More hair styles are more scalp regions in the tool.
- **The look (owner's choice, style C "lived-in working crew"):** realistic human proportions and faces, not comic.
  Working uniforms in muted khaki, olive, rust and slate, with sleeves rolled where the job is physical and a belt.
- **Uniforms** are in muted working colours from the doll's livery. The department's colour is the collar ring and
  the cuffs:
  - command: gold;
  - flight: blue;
  - engineering: amber;
  - science and sensors: green;
  - medical and life support: red;
  - operations and stores: grey.
- **Animation** is procedural and presentation only (`people/pose.lua`): breathing and weight shifts standing, a
  walking gait, sitting, typing at a console, talking gestures, and the head turning towards a point. The neck helps
  the head turn.
- **Portraits (owner's choice: 48 × 48):** the person's own head and shoulders, from the same figure.
  - They are rendered in software (`fk_human_portrait`) with a warm key light, a cool fill and a rim against a dark
    warm backdrop. Each pixel takes four by four samples, and the result is reduced to 32 colours by median cut.
  - Software rendering makes them the same on every platform and costs no GPU pass.
  - They are cached per person and drawn with HUD rectangles, in runs of one colour.
- **Children** wear their own clothes, not uniforms.
- **Names** come from syllable tables for several naming traditions, mixed (no real people), from a named stream.

## 5. Bridges

- **Stations:** every bridge in `dolls/bridges.lua` returns, beside its parts and lights, a station for each officer.
  A station is `{x, z, yaw}` round the eye, in the order of `crews/<doll>.lua`.
  - **The two kinds of station:** a desk facing sideways along a wall, or a desk facing any way. The desk's screen lies
    in its top, so the officer shows over it.
  - **Walker:** the co-pilot's chair beside the seat.
  - **Land Explorer:** three side stations behind the seat.
  - **Drop Ship:** the pilot and co-pilot at desks beside the seat, the loadmaster and the engineer at side stations
    behind. Its cabin grows from 6 × 5 m to 10 × 7 m.
  - **Continental Explorer:** six side stations in two rows.
  - **Space Station:** eight desks round its operations table, facing it.
- **Officers at their stations** (`people/aboard.lua`, presentation): seated and typing, each a figure of their own,
  in the doll's working colours with their department's trim.
  - At most two new figures are made a frame, so a bridge fills in over a few frames, not in one hitch.
  - Until the watches (phase 4), every officer is at their station.
- **The Crown, reworked:**
  - **The view:** the Crown stands at the aft edge of the bow tower's top. Its aft half and the observation balcony
    reach out over the tower's back face.
  - **The hall:** 80 m across instead of 300. Its ring of glass is open aft into the balcony, and every pane has a thin
    glint so the glass reads.
  - **The dais:** the command seat stands on a low round dais with a lit edge. It is 0.3 m high, not 1.2: the walk
    stays on one level and the seat's eye does not move.
  - **The stations:** a horseshoe of twelve desks, 9.5 m round the seat and open to the front. Each officer faces the
    dais over their desk.
  - **The star map:** on its 6 m table 16 m ahead, before the forward glass. The jump drive's glowing column stands
    behind the seat.
  - **The observation balcony:** 20 × 14 m, glass underfoot, overhead and round three sides (its sill is the rail).
    It looks aft down the ship's length: the dorsal plates, the racks and the jump ring.
  - **The seat moves with the Crown:** `def.seat`, `jsi.CROWN_AT` and the hull's dome. The lift to the keel deck
    stands to the side, out of the balcony's way.

## 6. Life aboard

- **Ship time:** three eight-hour watches.
- **Officers** stand two of the three watches. The rest of the day they eat at a galley, sleep in quarters or work at
  a workshop or lab, the same every day for the same person. About two thirds of a bridge is manned at any hour.
- **Everyone else** keeps a day of their own: one watch at their workplace, three meals at their mess, sleep in
  their cabin, and in the off hours their pastimes. The Jump Ship and the stations keep a town's day: a school
  morning, the courts and bars full in the evening, a quiet night watch.
  - Where people are is a pure function of the person and the hour (§1), never stored.
  - Only those in the loaded rooms are drawn: about 30 figures at most, the nearest first.
- **Reactions:**
  - **The Commander:** heads turn to them; a hand says a line when spoken to.
  - **Boarders:** officers stay at their stations; everyone else goes to their cabins and shuts the doors; children first.
  - **Docking, landing or a jump:** a short line and a look out of the nearest window.
- **Effects:** none of this changes the simulation, except where an officer is (on watch or not): a report needs an
  officer, and the talk is the officer's.

- **Built (phase 4):**
  - **Ship time** is the simulation's (`crews.clock()`: a game begins at 08:00), so it is the same in co-op and after a
    load. Officers' meal breaks are staggered by half an hour, so a bridge always has most of its officers.
  - **Who is where** (`people/aboard.lua`, presentation): an index of each roster's people by room, built 2,000 people a
    frame for each quarter hour of ship time (16,000 aboard the Jump Ship take eight frames). Each place a day names
    (work, mess, cabin, pastime, school) is a room type; a person takes one of the doll's rooms of that type by their
    number (shortcut: spread over the whole doll, not kept to a home district).
  - **Drawn:** the people in the rooms within 40 m, the nearest rooms first, 30 at most, at the room type's spots
    (chairs, stools, bunks, desks; a grid of free floor otherwise); those on their way walk the corridor from the lift
    to their room's door and step round the Commander; those on their way also ride in the keel car or the lift with
    the Commander. At most two new figures a frame; the 120 figures seen last are kept.
  - **Reactions:** heads turn to the Commander within 4 m; boarders aboard send all but the officers to their cabins
    (children are not sent first: the index moves everyone at once); a docking, a landing or a jump makes everyone drawn
    look up and out for six seconds, and the nearest says a line on the visor.

## 6b. Places aboard

Every doll gives its crew what a crew needs; the bigger the doll, the more of a town it is. Each place is a room
type with its own fixtures and lamps; cabin and mess counts follow the crew size.

| Doll | Cabins | To eat | To unwind | Other |
|---|---|---|---|---|
| Walker | 3 two-bunk cabins | a galley nook | — | — |
| Land Explorer | 24 two-berth cabins | a mess | a lounge with a bar corner, a gym | a sick bay |
| Drop Ship | 40 two-berth cabins | a mess | a bar, a gym, a rec room | a sick bay |
| Continental Explorer | 160 cabins on two decks | two messes, a galley | a bar, a gym, a sports court, a library, a quiet room | a med bay |
| Space Station | 1,500 cabins and 150 family cabins | three messes, a café, a restaurant | two bars, a sports court, a pool, a gym, a hydroponic park, a cinema | a school, a playground, a clinic, a market |
| Jump Ship | in its 21 districts, each a town of about 750 | a mess and a café in each district, restaurants | bars in every district; courts, pools, gyms; an arena, a park deck, a theatre | schools, playgrounds, a hospital, markets |

- **The Jump Ship's districts** (decks 4–24) are each laid out as a town: cabin streets, a square with the mess, the
  bar and the shops, a court and a school. Their names and the mix of places come from the district's seed.
- **Rooms are only built when near**, like the districts today, so the counts cost nothing until walked.
- **Built:** the places are room types in `interior/rooms.lua` (mess, café and restaurant, bar, lounge and rec room,
  gym, court and arena, pool, park, cinema and theatre, school, playground, market, library and quiet room; clinic is
  the med bay). Each doll's second deck ends with its places (`interior.PLACES`); every one of the Jump Ship's 21
  district decks has a mess, a café and a bar, the first under each stop a school and a playground, the last a market,
  and the middle one the stop's share of the courts, pools, gyms, the park, the arena, the theatre, the clinics and
  the restaurants (`jsi.TOWN`, the stops' places). Cabins are the quarters rooms, several people's cabins to one
  (shortcut: a cabin block, not a room each).

## 7. Talking

- **F at an officer:**
  - **Report:** their part of the doll in numbers (the sensors' contacts, the wear, the stores, the jump range, the
    stations aboard).
  - **How are you?:** small talk, or the next step of their thread when it is ready.
  - **Carry on.**
- **Threads** take three or four steps. Each step is ready after something the Commander did: contracts done, worlds
  visited, a find or a story step. The last step's payoff is the officer's bonus at 1.5 times, or a find (lore, a
  marker on the map).
- **Anyone else:** F at a crew member gives their name, their job and a line about their day or the place; they
  say where to find them ("Mess C at the evening meal").
- **Reports in flight:** events the ship AI reports today are reported, when an officer for them is aboard, by that
  officer: "HELM — INOUE: AUTOPILOT ENGAGED", with the portrait.

  | Event | Who reports it |
  |---|---|
  | autopilot, arrival | the pilot or helm |
  | contacts, hazards | sensors |
  | breaches, wear | engineering |
  | boarders | the first officer or operations |
  | deploys | the rack master or loadmaster |
  | jumps | the astrogator |
  | story finds | the first officer |

- **The journal's crew page** shows each doll's officers, with portraits, roles, bonuses and their threads' progress.

- **Built (phases 5 and 6):**
  - **The talk** (`dialogue/crew.lua`) is the dialogue's open talk, simulation state. The officers are found by the
    simulation: those on watch at their stations within 2.2 m. Anyone else is found by the view (the nearest within
    reach of those drawn) and sent with the use command; the simulation checks that their day puts them on the
    Commander's deck. An officer met off watch, at a meal or in a cabin, gives the officer's talk.
  - **Reports** are the officer's phrasing round the numbers of their part (by their first bonus key: the engines'
    wear, the air plant, the stores, the racks, the speed, the contacts, the drive's reach, contracts, credits, research,
    the suit, the keel line).
  - **Threads** are three steps, ready after 1, 3 and 6 contracts done in all (shortcut: contracts only, not worlds or
    finds); the last gives the officer's bonus at 1.5 times. Small talk changes once a ship day.
  - **Anyone else** says a line about where their day puts them and where to find them next: the mess, its deck and
    the hour.
  - **Reports in flight:** the first of each event's roles aboard the Commander's doll speaks it (`ship_ai.ROLES`), as
    "ROLE - SURNAME:", with the portrait beside the line. Jumps have no ship AI line, so the astrogator has none yet.
  - **The crew page** is a menu from the codex (X): the dolls with crews, three a page, then a doll's officers four a
    page with their portraits, bonuses (generated officers': half) and threads.
  - **The writing:** the 34 written officers each have a greeting, a report phrasing, three lines of small talk and a
    three-step thread (`crews/<doll>.lua`); the twelve archetypes a greeting, three report phrasings, small talk and
    a thread template with the officer's name, the world and the doll filled in (`crews/archetypes.lua`).

## 8. Rendering and performance

- People are drawn in the local slice like furniture. They are not instanced, because every person is unique, so
  their meshes are cached and only the near ones are drawn.
- Faces are morphed on a job and cached; only the near level of detail carries the full face.
- `tests/game/budgets.lua` gains the Crown with its twelve officers, a full mess at dinner and a crowded keel car.

## 9. Phases

| Phase | What |
|---|---|
| 1 · People | the figure, face, uniform, portrait and animation generators; a showcase scenario of faces (done) |
| 2 · Rosters | crews in the simulation, written officers' data, generated officers, bonuses wired to their factors, saves (done) |
| 3 · Bridges | officer stations in every cockpit; the Crown reworked (done) |
| 4 · Life aboard | everyone's day, families, the places aboard (cabins, messes, bars, courts, pools, schools), reactions |
| 5 · Talking | the crew dialogue, reports by officers with portraits, the journal's crew page |
| 6 · Writing | the 34 officers' lines and threads, the twelve archetypes |
| 7 · Proving | tests, goldens, budgets, CONCEPT decision 26, QA, CI, archive |

## 10. Risks

- **Faces at the internal resolution** are a few pixels from afar. They are made to read up close (the bridge, a
  talk) and by the portraits; from afar it is the uniform and the hair that tell people apart.
- **Head count:** 12,000 people are never all evaluated; only those in reach at the hour are. A test walks the
  whole ship at several hours and checks that no more than the budget are ever drawn.
- **Writing load:** 34 officers with threads. The threads are short (three or four steps) and their text sits in data
  files, so it can be rewritten freely.
- **Balance:** the bonuses multiply with research and modules; they are capped at the factor's existing range.

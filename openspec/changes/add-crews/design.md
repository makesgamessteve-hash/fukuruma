# Design: crews aboard the dolls

## 1. Who is aboard

| Doll | Bridge officers | Hands (a count, drawn in the rooms) |
|---|---|---|
| Walker | 1 | none: its cab holds two |
| Land Explorer | 3 | 8 |
| Drop Ship | 4 | 6 |
| Continental Explorer | 6 | 30 |
| Space Station | 8 | 120 |
| Jump Ship | 12, in the Crown | 2,000 |

- **The first doll of each kind** has its officers written by hand (34 people, §2). This is the doll the game starts
  with.
- **A station deployed later** (one for each new world) gets eight generated officers. Their names come from name
  tables, their faces from the generator, and their personality from one of twelve archetypes (§3), each with a
  three-step thread.
- **Rosters are simulation state:**
  `crews.state()[doll_id] = { officers = {{id, role, seed, name, archetype, thread = step}}, hands = n }`.
  - A roster is made when its doll first exists, from a named stream of the world seed and the doll's id, and saved
    with the game.
  - Games saved before crews existed get theirs made on load.
  - Ids are stable across saves and co-op.
- **Crews stay with their doll.** They do not follow the Commander out in the Exosuit, and they are not lost: there
  is no injury, no death and no morale.

## 2. The written officers

| Doll | Role | Name | In a line | Bonus (always, while the doll has its crew) |
|---|---|---|---|---|
| Walker | Co-pilot | Tamsin Okoro | a former mountain guide; dry, calm, counts steps | the Walker takes slopes 10 % steeper |
| Land Explorer | Driver | Ilya Brandt | talks to the engine; hates roads | the Land Explorer 10 % faster off its own tracks |
| Land Explorer | Navigator | Sun-mi Hale | maps everything twice | its sensor contacts last 50 % longer |
| Land Explorer | Engineer | Dario Quell | fixes what is not broken yet | its wear 25 % slower |
| Drop Ship | Pilot | Noor Vasquez-Lind | the best landing you never felt | autopilot transfers 10 % faster |
| Drop Ship | Co-pilot | Felix Ambe | reads the weather like a book | hazards on the way stop it 50 % farther off |
| Drop Ship | Loadmaster | Greta Solberg | everything strapped down twice | its galley stores last 25 % longer |
| Drop Ship | Flight engineer | Kofi Mensah-Hart | sings to the reactor | its wear 25 % slower |
| Continental Explorer | Pilot | Aurelio Danz | flies low for the view | 10 % faster below 5 km |
| Continental Explorer | Navigator | Hira Qadir | collects coastlines | landing sites show their distance from orbit |
| Continental Explorer | Sensors | Mateus Ferro | hears things in the static | its sensor range 15 % longer |
| Continental Explorer | Comms | Lena Arkwright | speaks to everyone, natives included | reputation gains 20 % larger |
| Continental Explorer | Engineer | Yusuf Kell | spreadsheets for everything | its wear 25 % slower |
| Continental Explorer | Medic | Ana Ribeiro | patches people and plants | the med bay heals 50 % faster |
| Space Station | Station chief | Irena Volk | strict, fair, misses her garden | contract pay 5 % higher |
| Space Station | Operations | Tobias Wren | runs on tea and lists | the teleport network ready 25 % sooner |
| Space Station | Survey | Mei Lin Achterberg | wants to name a mountain | one more landing site offered per survey |
| Space Station | Traffic control | Saul Ondine | talks every ship home | a Drop Ship catches its station 10 % faster |
| Space Station | Comms | Priya Varghese | collects rumours | rival spacefarers start 10 points friendlier |
| Space Station | Engineering | Bram Coetzee | builds models of the dolls | the station's wear 25 % slower |
| Space Station | Medical | Dr Hamid Rostami | worried about everyone | a clone wakes with a full suit |
| Space Station | Life support | Ines Calloway | grows the air | the suit's air lasts 10 % longer |
| Jump Ship | First officer | Marguerite Ashby-Kato | knew the sibling; does not say so at first | contract pay 5 % higher |
| Jump Ship | Helm | Rafael Inoue | never lets go of the stick | the Jump Ship turns 20 % faster |
| Jump Ship | Astrogator | Oyelaran Dube | names stars after people he misses | the jump range 10 % longer |
| Jump Ship | Jump-drive engineer | Kasimir Lund | afraid of the drive, loves it anyway | jumps leave the hull 50 % less worn |
| Jump Ship | Sensors | Elif Demir | sees patterns in the Makers' marks | its sensor range 15 % longer |
| Jump Ship | Comms | Joaquín Reyes | Harbour's gossip, in both directions | faction reputation gains 10 % larger |
| Jump Ship | Operations | Hanne Bakke | made the keel line run on time | the keel line and the lifts 20 % faster |
| Jump Ship | Chief engineer | Ngozi Adeyemi | knows every frame by its creak | the Jump Ship's wear 25 % slower |
| Jump Ship | Rack master | Viktor Halloran | keeps the twenty stations like a stable | a deployed station's galley starts full |
| Jump Ship | Flight control | Aiyana Torres | was a Drop Ship pilot; misses it | the Drop Ship's autopilot 10 % faster |
| Jump Ship | Medical officer | Dr Paulo Santangelo | collects patients' stories | the med bay heals 50 % faster |
| Jump Ship | Quartermaster | Freya Lindqvist | haggles for fun | galley stores 25 % longer; outpost prices 5 % lower |

- **Composition:** bonuses compose with research and the doll modules by multiplying the same factors. Where a
  factor has no hook yet, it gets one at the line that computes it (`sensors.range_factor`, `living.stores_factor`,
  `survival.heal_factor`, `chain.turn_factor`, ride and lift profiles).
- **Values:** these are a first balance, tuned in play like the rest (`docs/BALANCE.md`).

## 3. Archetypes (generated officers)

- **The twelve archetypes:** the veteran, the joker, the rookie, the scholar, the worrier, the stoic, the romantic,
  the collector, the tinkerer, the homesick, the believer (in the Makers) and the rival.
- **Each archetype has:** a greeting, three report phrasings, small talk, and a three-step thread template filled in
  with the officer's name, world and doll.
- **A generated officer's bonus** is their role's (§2), at half the written officer's value.

## 4. People

- **Figures** are built from hull parts and rigidly skinned on 16 bones: pelvis, spine, chest, neck, head, two arms
  of three, two legs of three. This is the creatures' skinning (`ecology.lua`) with more bones.
  - About 700 triangles each, built once per person and cached by their seed.
- **Variation from the seed:**
  - height (1.55 to 1.95 m) and build;
  - skin tone (a wide range), face shape, eyes (shape, colour), brows, nose, mouth, age (lines, grey);
  - hair: fourteen styles and natural colours, with a dyed one now and then; facial hair;
  - accessories: glasses, earrings, a headset.
- **The look** matches the game's style (decision 20, anime science fiction): clean shapes, slightly large eyes,
  readable from two metres at the internal resolution.
- **Uniforms** are in their doll's livery colours, with a role trim on the shoulders and cuffs:
  - command: gold;
  - flight: blue;
  - engineering: amber;
  - science and sensors: green;
  - medical and life support: white with red;
  - operations and stores: grey.
- **Animation** is procedural, presentation only: idle breathing and weight shifts, walking (the creatures' gait),
  sitting, typing at a console, the head turning to look at the Commander within 4 m, and talking gestures.
- **Portraits:** a 24 × 24 pixel face from the same parameters, drawn with HUD rectangles beside a speaker's line, in
  dialogue and on the crew page.
- **Names** come from syllable tables for several naming traditions, mixed (no real people), from a named stream.

## 5. Bridges

- **Stations:** every cockpit gets a station for each officer: a desk with a lit screen and a chair, as in
  `bridges.lua`, placed by a `crew` list in each cockpit's definition.
  - **Walker:** a second seat beside the Commander's.
  - **Land Explorer:** three stations behind the seat.
  - **Drop Ship:** a flight deck with the pilot and co-pilot forward, the loadmaster and engineer behind.
  - **Continental Explorer:** six stations in two rows.
  - **Space Station:** eight around its operations table.
  - The Land Explorer's, the Drop Ship's and the Continental Explorer's cabins grow where they need the room.
- **Officers on watch** sit at their stations, typing and looking at their screens, and turn to the Commander when
  spoken to.
- **The Crown, reworked:**
  - **The view:** the Crown moves to the aft edge of the bow tower's top, its aft half over the tower's back face. The
    whole length of the ship, its racks and stations lie below it.
  - **The hall:** 80 m across instead of 300.
  - **The dais:** the Commander's seat on a dais 1.2 m high in the middle, with steps. On the floor it is solid: the
    walk stays on one level.
  - **The stations:** a horseshoe of twelve officer stations round the dais, open to the front, where the round star
    map table (6 m) stands before the forward glass.
  - **The observation floor:** aft, a third of the floor is glass with a rail, looking straight down the tower's back
    face at the keel and the racks.
  - **The dome:** every pane gets a thin glint across it and the lintel a lit ring, so the glass reads where there is
    nothing behind it.
  - **The seat moves with the Crown:** `def.seat`, `jsi.CROWN_AT` and the lift's shaft.

## 6. Life aboard

- **Ship time:** three eight-hour watches.
- **Officers** stand two of the three watches. The rest of the day they eat at a galley, sleep in quarters or work at
  a workshop or lab, the same every day for the same person. About two thirds of a bridge is manned at any hour.
- **Hands** fill rooms by the hour: galleys at mealtimes, workshops by day, quarters at night. In the Jump Ship they
  also fill its concourses, galleries and keel cars.
  - Hands are presentation only: placed from the room, the hour and a slot.
  - Only those within the rooms' load distance are drawn: about 30 figures at most.
- **Reactions:**
  - **The Commander:** heads turn to them; a hand says a line when spoken to.
  - **Boarders:** officers stay at their stations; hands go to their quarters and shut the doors.
  - **Docking, landing or a jump:** a short line and a look out of the nearest window.
- **Effects:** none of this changes the simulation, except where an officer is (on watch or not): a report needs an
  officer, and the talk is the officer's.

## 7. Talking

- **F at an officer:**
  - **Report:** their part of the doll in numbers (the sensors' contacts, the wear, the stores, the jump range, the
    stations aboard).
  - **How are you?:** small talk, or the next step of their thread when it is ready.
  - **Carry on.**
- **Threads** take three or four steps. Each step is ready after something the Commander did: contracts done, worlds
  visited, a find or a story step. The last step's payoff is the officer's bonus at 1.5 times, or a find (lore, a
  marker on the map).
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

## 8. Rendering and performance

- People are drawn in the local slice like furniture. They are not instanced, because every person is unique, so
  their meshes are cached and only the near ones are drawn.
- `tests/game/budgets.lua` gains the Crown with its twelve officers and a full galley.

## 9. Phases

| Phase | What |
|---|---|
| 1 · People | the figure, face, uniform, portrait and animation generators; a showcase scenario of faces |
| 2 · Rosters | crews in the simulation, written officers' data, generated officers, bonuses wired to their factors, saves |
| 3 · Bridges | officer stations in every cockpit; the Crown reworked |
| 4 · Life aboard | watches, hands in the rooms, reactions |
| 5 · Talking | the crew dialogue, reports by officers with portraits, the journal's crew page |
| 6 · Writing | the 34 officers' lines and threads, the twelve archetypes |
| 7 · Proving | tests, goldens, budgets, CONCEPT decision 26, QA, CI, archive |

## 10. Risks

- **Faces at the internal resolution** are a few pixels from afar. They are made to read up close (the bridge, a
  talk) and by the portraits; from afar it is the uniform and the hair that tell people apart.
- **Writing load:** 34 officers with threads. The threads are short (three or four steps) and their text sits in data
  files, so it can be rewritten freely.
- **Balance:** the bonuses multiply with research and modules; they are capped at the factor's existing range.

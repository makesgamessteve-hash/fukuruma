# Proposal

## Why

The dolls are empty. Decision 7 kept the Commander alone aboard, with the ship AI and drones, and decision 15 kept
Harbour's people helmeted and faceless. The owner now wants crews aboard the dolls after all, and above all a unique
bridge crew on every doll. They also want the Jump Ship's bridge, the Crown, reworked: today it is too big, too
empty, and the ship it should overlook is hidden under the bow tower.

The owner's choices (2026-12-01):
- **Role:** a living ship with light roles. The crew work, eat and sleep aboard, man the bridge and talk to the
  Commander. Each bridge officer gives one bonus and has a short story thread of their own. There are no management
  screens: no hiring, no morale, no losses.
- **Look:** faces and names.
- **Bridge crews:** large on the big dolls.
- **Voices:** text only.

## What Changes

- **People:** a generator for human figures.
  - Each figure has a body of its own (height, build), a face of its own (skin, eyes, brows, nose, mouth, hair, age,
    accessories), a uniform in its doll's colours and its role's trim, and a pixel portrait for the HUD.
  - Figures are built from hull parts and rigidly skinned, with procedural animation: standing, walking, sitting,
    working a console, turning to look, talking.
- **Rosters:** every doll has a crew in the simulation, made when the doll first exists from the world seed and
  saved with the game.
  - **Bridge officers** have a name, a role, a bonus, a personality and a story thread. Bridge crews are, from small
    to large: Walker 1, Land Explorer 3, Drop Ship 4, Continental Explorer 6, Space Station 8, Jump Ship 12.
  - **The first doll of each kind** has officers written by hand: 34 people. Stations deployed later (one for each
    new world) get crews generated from personality archetypes.
  - **Hands:** the rest of the crew is a count per doll, drawn as people in its rooms.
- **Bridges:** every cockpit gets a station for each of its officers.
  - **The Crown is reworked:**
    - it moves to the aft edge of the bow tower, so the length of the ship lies below it;
    - the hall shrinks to 80 m across, with a raised command dais, a horseshoe of twelve officer stations and the star
      map table;
    - an observation floor of glass looks down along the ship;
    - the dome gets highlights on its panes so the glass reads.
- **Life aboard:** a day of shifts. Officers are at their stations on duty, then at the galley, in their quarters or
  at the workshop; the hands do likewise. People react:
  - they turn to the Commander and greet them;
  - with boarders aboard, they go to their quarters and the doors shut;
  - when the doll docks or lands, they look out.
- **Talking:** F at a crew member.
  - **Officers** give a report on their part of the doll (the sensors, the wear, the stores, the jump range), say a
    line or two of small talk, and carry on their own story thread.
  - **Hands** say a line.
  - **Reports:** events the ship AI reports today are reported by the officer whose job it is, with their portrait,
    when one is aboard. The ship AI keeps the Exosuit and an empty doll.
- **The journal** gets a crew page: each doll's officers, their portraits, roles, bonuses and how far their stories
  have gone.

## Impact

- New: `data/scripts/people/` (the figure, face, uniform, portrait and animation generators), `crews.lua` (rosters,
  schedules, bonuses, reports), `data/scripts/crews/<doll>.lua` (the written officers),
  `data/scripts/dialogue/crew.lua`.
- Changed:
  - `dolls/cockpits/*.lua`, `dolls/bridges.lua`, `dolls/cockpit.lua`: officer stations;
  - `dolls/jump_ship.lua`, `dolls/jump_ship_interior.lua`: the Crown;
  - `ship_ai.lua`: officers' lines;
  - `main.lua`: drawing people, HUD portraits;
  - `thieves.lua`: the crew's reaction;
  - `research.lua`, `living.lua`, `contracts.lua`, `sensors.lua`: bonuses composed with the crew's.
- The existing `crew.lua` (Harbour's crowds) is renamed `crowds.lua`; Harbour keeps its helmeted crowds.
- CONCEPT: decision 26 amends 7 and 15.
- Goldens of every bridge and of many rooms change on purpose.

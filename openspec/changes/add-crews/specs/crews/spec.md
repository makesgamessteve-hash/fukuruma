## ADDED Requirements

### Requirement: Every doll has a crew
Every doll but the Exosuit SHALL have a crew. Its bridge officers SHALL each have a name, a face, a role, a bonus and
a story thread of their own. Its hands SHALL be shown in its rooms. Rosters SHALL be part of the simulation, made from
the world seed when their doll first exists and kept in saved games. The first doll of each kind SHALL have its
officers written by hand.

#### Scenario: The bridge crew
- **WHEN** the Commander walks onto the Jump Ship's bridge
- **THEN** its officers on watch sit at their stations, each a different person with their own face and name

#### Scenario: A new station
- **WHEN** a Space Station is deployed at a new world
- **THEN** it has eight officers of its own, the same every time for the same game

### Requirement: Officers help and talk
Each officer SHALL give their bonus while their doll has its crew. The use command at an officer SHALL open a talk
with a report on their part of the doll, small talk and the next step of their thread. Events the ship AI reports
SHALL be reported by the officer whose job it is when one is aboard, with their portrait.

#### Scenario: A report
- **WHEN** the Commander asks the Jump Ship's chief engineer for a report
- **THEN** the engineer tells the Jump Ship's wear

#### Scenario: Autopilot
- **WHEN** the Drop Ship's autopilot is engaged with its crew aboard
- **THEN** its pilot reports it, with their portrait

### Requirement: Life aboard
Crews SHALL keep watches: officers at their stations on duty, and at galleys, quarters and workshops otherwise. Hands
SHALL fill rooms by the hour. People SHALL turn to the Commander nearby, and hands SHALL go to their quarters while
boarders are aboard. None of this SHALL change the simulation beyond where officers are.

#### Scenario: Dinner
- **WHEN** the Commander walks into a galley at the evening meal
- **THEN** crew members sit at its tables

### Requirement: The Crown overlooks the ship
The Jump Ship's bridge SHALL stand at the aft edge of the bow tower's top, 80 m across, with the Commander's seat on a
dais, twelve officer stations round it, the star map before the forward glass and a glass observation floor aft from
which the length of the ship is in view.

#### Scenario: Looking down the ship
- **WHEN** the Commander stands on the Crown's observation floor and looks aft
- **THEN** the keel, the racks and the folded stations are in view below

# doll-chain Specification

## Purpose

The Fukuruma chain: its dolls as data, where they stand, and how the Commander deploys, recalls and boards them.

## Requirements

### Requirement: Dolls are data
Every doll SHALL be defined in Lua: its size, what it carries docked, where it stands once deployed, its seat and its
hull parts. Mods SHALL add dolls the same way. Each doll's hull SHALL be built from its parts at its real size, or drawn
from the model it names.

#### Scenario: The registry
- **WHEN** the dolls are listed
- **THEN** the Jump Ship is 220 km, the Space Station 31 km, the Drop Ship 12 km, the Continental Explorer 6.7 km,
  the Land Explorer 1.44 km, the Walker 72 m and the Exosuit 3.6 m, and each hull is about its doll's size

### Requirement: The chain
The simulation SHALL hold which dolls are out in the world, where they stand, what each holds docked, and which one
the Commander is in. A new game SHALL start with the whole chain out, from the Jump Ship down to the Exosuit, and the
Commander on foot. The chain SHALL be part of the saved game.

#### Scenario: From the range
- **WHEN** a new game starts and the Commander looks south from the range
- **THEN** the chain stands there, matching the reference image

### Requirement: Deploy, recall, board
The Commander SHALL be able to:
- deploy a doll that the current doll holds docked, beside it;
- recall a child doll that has no doll of its own out;
- board the parent doll or a child doll within reach, and look out from its seat.

Commands that break these rules SHALL change nothing. Away from the Exosuit, the suit SHALL stand still.

#### Scenario: Up the chain and back
- **WHEN** the Commander boards the Walker, the Land Explorer and the Continental Explorer in turn, then comes back down
- **THEN** each seat's view matches its reference image, and the Commander is on foot in the Exosuit again

#### Scenario: The Exosuit in and out
- **WHEN** from the Walker the Commander recalls the Exosuit and deploys it again
- **THEN** the suit stands beside the Walker

### Requirement: Watching the chain
At a doll's controls, the survey drone SHALL circle that doll at a distance scaled to its size, and SHALL see it and
what rides in its open bays. The ship AI SHALL name each deploy, recall, boarding, shuttle and autopilot event in a
line of text. A deployed doll SHALL be seen easing out of its parent. Dolls SHALL be drawn at any distance.

#### Scenario: From the Walker and the Land Explorer
- **WHEN** the Commander boards the Walker, looks through the drone, then deploys a Walker from the Land Explorer
- **THEN** the ship AI greets the Commander, the drone circles the Walker, the new Walker eases out of the Land
  Explorer, and the views match the reference images

#### Scenario: The Jump Ship from its drone
- **WHEN** the Commander at the Jump Ship's controls looks through the drone
- **THEN** the Jump Ship is in view with its folded stations in their racks

### Requirement: Solid legs
The legs of the dolls standing on the ground SHALL be solid to the suit and to other bodies. They SHALL move with
their doll and be gone once it is recalled.

#### Scenario: Walking into a Walker's leg
- **WHEN** the suit walks straight at one of the Walker's legs
- **THEN** it stops at the leg, and after a recalled Walker its legs are gone from the physics world

### Requirement: The whole chain, down and back up
The Commander SHALL be able to travel the whole chain in one run, in first person: up from the Exosuit to the Jump
Ship, down again to a freshly deployed Exosuit and walk on, and back up with every new doll recalled into its parent's
hold.

#### Scenario: The Fukuruma test
- **WHEN** the Fukuruma test runs from a new game
- **THEN** every step succeeds, and the views on foot and back on the Jump Ship match the reference images

### Requirement: Detailed, closed hulls
Every doll's hull SHALL be built from closed parts, with no open edges, and its joints SHALL overlap so that no gaps
show. Hulls MAY have glowing parts (windows, engines, beacons) drawn with emission. Nothing SHALL stand in front of a
doll's seat at eye height.

#### Scenario: Closed parts
- **WHEN** every part kind and every doll's hull is built
- **THEN** every edge is shared by two triangles

#### Scenario: A station in orbit
- **WHEN** the drone looks at the Space Station from 56 km away in orbit
- **THEN** the station is drawn with its rings, spokes and solar arrays, not clipped away

### Requirement: The Drop Ship carries a Continental Explorer
The Drop Ship SHALL be big enough to hold a Continental Explorer, and SHALL carry one in its hold. From its seat, the
Commander SHALL be able to set it down and to take aboard a Continental Explorer near it that has nothing out.

#### Scenario: Taking one aboard and setting it down
- **WHEN** a Continental Explorer stands near a Drop Ship and the Commander, at the Drop Ship's controls, recalls it
  and then deploys it
- **THEN** it goes into the Drop Ship's hold, and comes out again with the Drop Ship as its parent

#### Scenario: The way up
- **WHEN** a new game starts
- **THEN** the Drop Ship that brought the Continental Explorer down waits beside it, its hold empty

### Requirement: Continental Explorers leave stations in Drop Ships
A Space Station SHALL carry one Drop Ship, holding a Continental Explorer. A station SHALL NOT deploy a Continental
Explorer itself. At the start, the Continental Explorer's parent SHALL be the Drop Ship waiting beside it.

#### Scenario: Deploying from a station
- **WHEN** the Commander at a station's controls deploys while its Drop Ship is aboard
- **THEN** the Drop Ship comes out with a Continental Explorer aboard, and a Continental Explorer cannot be deployed
  directly

#### Scenario: One Drop Ship per station
- **WHEN** the station's Drop Ship is already out and the Commander deploys another
- **THEN** nothing comes out

### Requirement: Harbour, the eighth doll
The chain SHALL have Harbour above the Jump Ship: a doll in orbit of the home world that holds the Jump Ship docked,
cannot be steered, and is walked like the others.

#### Scenario: The berth
- **WHEN** a story game starts
- **THEN** Harbour is in orbit of the home world, its berth empty: the Jump Ship is out

### Requirement: A doll docked whole
A doll docked at Harbour SHALL be kept as it is and put back as the same doll when it is launched again.

#### Scenario: The same ship
- **WHEN** the Jump Ship is docked and launched again
- **THEN** it has the same ID, hold and modules as before

### Requirement: Every doll fits where it rides
A doll def MAY list bays (`bays[kind] = {size, turn, at, shown}` in hull units) and `folded`. Every carried doll,
folded where it folds, SHALL fit its bay on every axis; a carrier SHALL have a bay for each doll it carries of that
kind, its bays SHALL NOT overlap, and a carried doll without a bay SHALL fit inside its carrier's bounding box.

#### Scenario: The physical fit
- **WHEN** every doll's bays are checked against the stowed hulls of what they carry
- **THEN** each fits, the bays hold the counts and do not overlap

### Requirement: The Jump Ship is a carrier
The Jump Ship SHALL carry twenty folded Space Stations, one per world it may survey in a system, and a Drop Ship;
each Space Station SHALL hold one Drop Ship in its hangar drum. The folded stations SHALL be seen in their racks at
any distance.

#### Scenario: The counts
- **WHEN** the dolls are listed
- **THEN** the Jump Ship carries twenty Space Stations and the Space Station one Drop Ship

#### Scenario: The carrier's open racks
- **WHEN** the Jump Ship is drawn with nineteen stations aboard
- **THEN** nineteen folded stations are drawn in its racks, and never more than its twenty bays

#### Scenario: A station unfolds
- **WHEN** a Space Station is deployed from the Jump Ship
- **THEN** it eases out folded, then its rings and command arm open over six seconds, without changing the simulation

#### Scenario: The racks from the Crown
- **WHEN** the Commander looks aft from the Crown's balcony
- **THEN** the folded stations stand in their racks below

### Requirement: Doll damage
A doll's damage (0 to 1, from sinkholes and behemoths) SHALL slow it and shorten its sensors' range, both by half its
damage. A damaged doll SHALL still deploy and drive. Its damage SHALL be kept when it is recalled into a hold and
deployed again, until the Harbour yard repairs it.

#### Scenario: A damaged Walker
- **WHEN** a Walker 60 % damaged is recalled and deployed again
- **THEN** it is still 60 % damaged, moving and seeing at 70 %

### Requirement: Dolls stay at their world
What the Jump Ship deployed at a world SHALL stay there when it goes to another world or another star, and SHALL be
where it stood when the Jump Ship comes back. A landed Drop Ship SHALL stay on the ground until it climbs.

#### Scenario: To another planet and back
- **WHEN** the Jump Ship cruises to another planet of the system and back
- **THEN** there it finds that planet's station, and back home the dolls on the ground stand where they stood

## ADDED Requirements

### Requirement: Interior style
A doll whose definition names a style SHALL show its insides as a Maker shell with people's fittings: ribbed shell
walls, cladding with the doll's livery, surfaces and heights by room type, fitted corridors, doorways framed by nested
arches with a status bar and a sign, and furnished rooms with small things in them. The style SHALL be presentation
only: it SHALL NOT change where the Commander can walk.

#### Scenario: A styled corridor
- **WHEN** the Commander stands in the Walker's corridor
- **THEN** it shows the shell's ribs, pipes under the ceiling, light strips along the floor and a framed, signed doorway for each room

#### Scenario: A door's status
- **WHEN** a room's door is shut
- **THEN** the bar over its doorway is red, and green again when it is opened

### Requirement: Big spaces
In a styled doll the hangars SHALL show the Makers' arches, floodlights, lane markings and what people left by the
door, and the big bridges SHALL show nested arches, floor inlays, the doll's livery and light coves.

#### Scenario: A hangar
- **WHEN** the Commander steps off the tram in a hangar of the Jump Ship
- **THEN** the hall shows its arches and floodlights, and a gantry, crates and a catwalk stand by the door

### Requirement: Windows
Rooms on the hull side of a styled doll SHALL have windows onto the world outside.

#### Scenario: Looking out
- **WHEN** the Commander stands at the window of the Walker's quarters
- **THEN** the land the Walker stands on is seen through it

### Requirement: Living interiors react
In a styled doll the lamps SHALL be brightest where the Commander is, status lights SHALL blink, a service drone SHALL
move along the corridor, and while boarders are aboard the lamps SHALL turn red and pulse.

#### Scenario: Boarders aboard
- **WHEN** a boarding party is in the doll the Commander walks
- **THEN** its lamps are red and pulsing until the party has left

### Requirement: The rooms show what was found
A styled doll's rooms SHALL show a painting for each world the Commander has landed on (up to the frames there are),
the artifacts recovered, and the keepsake of the Commander's sibling.

#### Scenario: A new world
- **WHEN** the Commander has landed on a world not seen before
- **THEN** a painting in that world's colour hangs in the quarters

# vessel-interiors Specification

## Purpose

The dolls' insides, made for people: rooms, doors, the suit bay and hangars walked as a human, the use command, hangar boarding and the trams along the hangars.

## Requirements

### Requirement: Trams along the hangars
A doll with hangars SHALL have a tram stop at the end of its corridor and one beside each docked doll's boarding lift. Using a
stop SHALL ride to the next stop, wrapping round, in at most a few seconds.

#### Scenario: To the Space Station's hangar
- **WHEN** the Commander takes the tram twice from the Jump Ship's corridor
- **THEN** the Commander gets off beside the Space Station's boarding lift and can board it

### Requirement: Ambient drones
Drone bays and hangars SHALL have drones flying about. They SHALL be presentation only.

#### Scenario: A hangar
- **WHEN** the Commander stands in a hangar
- **THEN** drones circle in it, and the simulation state does not depend on them

### Requirement: Rooms made for people
Every doll SHALL have a fixed interior at human scale:
- a corridor from its bridge, where the doll's seat is;
- side rooms behind doors: a suit bay where the doll carries the Exosuit, the Jump Ship's clone bay, and quarters;
- one hangar per kind of doll it carries, holding that doll at full scale with a boarding lift up into it.

#### Scenario: The Walker's rooms
- **WHEN** the Walker's interior is built
- **THEN** its seat, its suit bay and its exit can all be stood at, and its bridge seat is where the doll's seat is

### Requirement: Walking as a human
Inside a doll, the Commander SHALL walk as a human. Walls SHALL stop the Commander, who slides along them. A shut
door SHALL block the way, and a door SHALL NOT close on the Commander standing in it. Door states SHALL be saved.

#### Scenario: A shut door
- **WHEN** the Commander shuts the suit bay door, saves, opens it, and loads
- **THEN** the door is shut again and the Commander cannot walk through it until it is opened

### Requirement: The use command
F, the gamepad's B or the touch use button SHALL do what is in reach, and the visor SHALL show what it would do:
- go in through the suit bay from the Exosuit;
- stand up from the seat;
- take the controls;
- open or close a door;
- ride the boarding lift up into a docked doll, and down again;
- launch a docked doll from its bridge;
- suit up in the suit bay and go out.

#### Scenario: In and out of the Walker
- **WHEN** the Commander presses F beside the Walker, walks to its bridge, takes the controls, stands up, goes to the
  suit bay and presses F
- **THEN** the Commander is first inside on foot, then at the Walker's controls, and finally outside in the Exosuit

#### Scenario: Boarding a docked Drop Ship
- **WHEN** the Commander rides the Drop Ship's boarding lift up in the Jump Ship's hangar and uses its seat
- **THEN** the Drop Ship launches from the hold with the Commander at its controls

### Requirement: Rooms for living in every doll
Every doll except the Exosuit SHALL have a galley, quarters, a bath, a med bay, an engine room and a cargo deck, with
more quarters the bigger it is. Dolls from 1 km SHALL also have a workshop, a lab, life support and a drone bay. Dolls
from 6 km SHALL also have a biotope. Each room type SHALL have its own furniture and lights; each but the bath, life
support, the cargo deck and the drone bay SHALL have one fixture the Commander uses.

#### Scenario: A big doll's rooms
- **WHEN** the Continental Explorer's layout is made
- **THEN** it has all these rooms, a biotope taller than the other rooms, and a fixture in each room that has a use

### Requirement: Rooms stream around the Commander
Rooms SHALL be built only near the Commander on foot, a few a frame, and SHALL be let go when far. The corridor and
the hangars SHALL stay built. A door that opens or shuts SHALL rebuild only its room.

#### Scenario: Walking down a long doll
- **WHEN** the Commander walks from one end of the Jump Ship's corridor to the other
- **THEN** the rooms at the far end are built, and those left behind beyond the unload distance are let go

### Requirement: Lamps per room
Each room type SHALL have its own lamps, in colours that suit what the room is for, and the first SHALL be able to
cast shadows. The corridor SHALL have lamps along it. The nearest lamps SHALL be drawn.

#### Scenario: Walking down the corridor
- **WHEN** the Commander walks along a corridor past rooms
- **THEN** the lamps nearest the Commander light the way, and each room's lamps light it in its own colours

### Requirement: Furniture is solid
The furniture of rooms SHALL block walking, and every fixture SHALL stay reachable from the free floor.

#### Scenario: The galley table
- **WHEN** the Commander walks into the galley's table
- **THEN** the walk stops at the table

### Requirement: Decks joined by lifts
Dolls of about 1.4 km and more SHALL have decks below the main deck, more the bigger the doll. Each deck's rooms SHALL
follow a theme, the same in every game for that kind of doll. A lift lobby SHALL join each deck to the ones above and
below it.

#### Scenario: Down a deck
- **WHEN** the Commander uses the lift down on the Continental Explorer's main deck
- **THEN** the Commander stands on deck 2 beside its lift, and that deck's rooms stream in around the Commander

### Requirement: Changes kept per deck
A door's state SHALL be kept for its deck. Only changed doors SHALL be stored.

#### Scenario: A door on a lower deck
- **WHEN** the Commander shuts a door on deck 2
- **THEN** it stays shut on deck 2, and the door of the same name on the main deck stays open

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

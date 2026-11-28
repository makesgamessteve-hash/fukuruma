# vessel-interiors Specification

## Purpose

The dolls' insides, made for people: rooms, doors, the suit bay and hangars walked as a human, the use command, hangar boarding and the trams along the hangars.

## Requirements

### Requirement: Trams along the hangars
A doll with hangars SHALL have a tram stop at the end of its corridor and one beside each docked doll's ramp. Using a
stop SHALL ride to the next stop, wrapping round, in at most a few seconds.

#### Scenario: To the Space Station's hangar
- **WHEN** the Commander takes the tram twice from the Jump Ship's corridor
- **THEN** the Commander gets off beside the Space Station's ramp and can board it

### Requirement: Ambient drones
Drone bays and hangars SHALL have drones flying about. They SHALL be presentation only.

#### Scenario: A hangar
- **WHEN** the Commander stands in a hangar
- **THEN** drones circle in it, and the simulation state does not depend on them

### Requirement: Rooms made for people
Every doll SHALL have a fixed interior at human scale:
- a corridor from its bridge, where the doll's seat is;
- side rooms behind doors: a suit bay where the doll carries the Exosuit, the Jump Ship's clone bay, and quarters;
- one hangar per kind of doll it carries, holding that doll at full scale with a ramp up into it.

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
- walk up a ramp into a docked doll, and down it again;
- launch a docked doll from its bridge;
- suit up in the suit bay and go out.

#### Scenario: In and out of the Walker
- **WHEN** the Commander presses F beside the Walker, walks to its bridge, takes the controls, stands up, goes to the
  suit bay and presses F
- **THEN** the Commander is first inside on foot, then at the Walker's controls, and finally outside in the Exosuit

#### Scenario: Boarding a docked Drop Ship
- **WHEN** the Commander walks up the Drop Ship's ramp in the Jump Ship's hangar and uses its seat
- **THEN** the Drop Ship launches from the hold with the Commander at its controls

### Requirement: Rooms for living in every doll
Every doll except the Exosuit SHALL have a galley, quarters, a bath, a med bay, an engine room and a cargo deck, with
more quarters the bigger it is. Dolls from 1 km SHALL also have a workshop, a lab, life support and a drone bay. Dolls
from 6 km SHALL also have a biotope. Each room type SHALL have its own furniture and lights, and one fixture the
Commander uses.

#### Scenario: A big doll's rooms
- **WHEN** the Continental Explorer's layout is made
- **THEN** it has all these rooms, a biotope taller than the other rooms, and a fixture in each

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

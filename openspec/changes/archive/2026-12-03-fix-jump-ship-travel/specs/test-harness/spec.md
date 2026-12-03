## ADDED Requirements

### Requirement: The teleport menu
For testing, F2 SHALL open a menu of the dolls out in this system, then a doll's decks, then the places on a deck
(its seat, tram stops, lifts, ramps and rooms). A choice SHALL put the Commander there on foot, at the doll's
controls, or out in the Exosuit, as a command of the simulation. Every place offered SHALL be free floor.

#### Scenario: To the Crown
- **WHEN** the Commander opens the teleport menu and chooses the Jump Ship, the Crown and its seat
- **THEN** they stand on the Crown beside the seat

#### Scenario: Every place
- **WHEN** the places of every deck of every doll are listed
- **THEN** each is free floor on its deck

## ADDED Requirements

### Requirement: Lamps per room
Each room type SHALL have its own lamps, in colours that suit what the room is for, and the first SHALL be able to
cast shadows. The corridor SHALL have lamps along it. The nearest lamps SHALL be drawn.

#### Scenario: Walking down the corridor
- **WHEN** the Commander walks along a corridor past rooms
- **THEN** the lamps nearest the Commander light the way, and each room's lamps light it in its own colours
